# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Bids
  # Applies a batch of grid cell patches, recalculates via Calc::Engine, returns refreshed grid JSON.
  class BatchPatch
    ALLOWED = {
      "bid_item" => %w[qty description unit sold_unit_price owner_item_no lump_amount item_type],
      "activity" => %w[qty description production_rate duration_hours calc_mode rationale_note rationale_tags],
      "activity_resource" => %w[
        qty base_rate utilization_factor waste_pct
        ownership_rate operating_rate standby_rate use_standby rationale_note rationale_tags
      ],
      "bid_summary" => %w[unbalance_rationale]
    }.freeze

    SUGGESTED_RATIONALE_TAGS = %w[wet_soil tight_access night_work union_rule].freeze

    NUMERIC_FIELDS = %w[
      qty lump_amount production_rate duration_hours base_rate utilization_factor waste_pct sold_unit_price
      ownership_rate operating_rate standby_rate
    ].freeze

    RATE_FIELDS = %w[base_rate ownership_rate operating_rate standby_rate].freeze
    RATIONALE_WATCH_FIELDS = (%w[production_rate] + RATE_FIELDS).freeze
    OVERRIDE_THRESHOLD = BigDecimal("0.10")

    def self.call!(bid_revision:, patches:)
      new(bid_revision, patches).call!
    end

    def initialize(bid_revision, patches)
      @revision = bid_revision
      @patches = Array(patches)
      @rationale_prompts = []
      @unbalance_prompt_queued = false
    end

    def call!
      @revision.with_lock(requires_new: true) { perform_locked! }
    end

    private

    def perform_locked!
      raise Bids::FrozenError, "revision is frozen" if @revision.frozen?

      BidRevision.transaction do
        @patches.each { |patch| apply_one!(patch) }
        @revision.recalculate!
      end

      GridSerializer.call(@revision.reload).merge(rationale_prompts: @rationale_prompts)
    end

    def apply_one!(patch)
      kind = patch.fetch("kind").to_s
      record_id = patch.fetch("id")
      field = patch.fetch("field").to_s
      value = patch["value"]

      allowed = ALLOWED[kind]
      raise ArgumentError, "unknown kind #{kind}" unless allowed
      raise ArgumentError, "field #{field} not editable on #{kind}" unless allowed.include?(field)

      record = find_record(kind, record_id)
      before = record.public_send(field) if RATIONALE_WATCH_FIELDS.include?(field) && record.respond_to?(field)
      coerced = coerce(field, value)
      if field == "lump_amount" && (!record.indirect? || record.activities.exists?)
        raise ArgumentError, "Only empty indirect items support a lump sum"
      end
      if field == "owner_item_no" && @revision.bid_items.where.not(id: record.id).exists?(owner_item_no: coerced)
        raise ArgumentError, "Item number already exists"
      end
      if field == "item_type" && coerced != "indirect" && record.lump_amount.present?
        raise ArgumentError, "Clear the lump sum before reclassifying this item"
      end
      if field == "qty" && kind == "activity_resource" && record.material? && record.qty_per_unit.present?
        field = "qty_per_unit"
      end
      attrs = { field => coerced }
      if field == "item_type" && coerced != "direct"
        attrs.merge!(balanced_unit_price: "0")
      end

      if kind == "activity_resource" && RATE_FIELDS.include?(field)
        attrs["rate_source_lineage"] = "activity_override"
      end

      record.update!(attrs)
      maybe_queue_rationale_prompt!(kind: kind, record: record, field: field, before: before, after: coerced)
      maybe_queue_unbalance_prompt!(kind: kind, record: record, field: field, after: coerced)
    end

    def maybe_queue_rationale_prompt!(kind:, record:, field:, before:, after:)
      return unless RATIONALE_WATCH_FIELDS.include?(field)
      return unless kind.in?(%w[activity activity_resource])
      return if record.respond_to?(:rationale_note) && record.rationale_note.present?
      return if record.respond_to?(:rationale_tags) && Array(record.rationale_tags).any?
      return unless significant_override?(before, after)

      @rationale_prompts << {
        kind: kind,
        id: record.id,
        field: field,
        before: before && Bids::DecimalFormat.call(before),
        after: after && Bids::DecimalFormat.call(after),
        capture_tags: true,
        suggested_tags: SUGGESTED_RATIONALE_TAGS,
        message: "Rate override >10% on #{field} (#{Bids::DecimalFormat.call(before)} → #{Bids::DecimalFormat.call(after)}). Optional rationale?"
      }
    end

    def maybe_queue_unbalance_prompt!(kind:, record:, field:, after:)
      return unless kind == "bid_item" && field == "sold_unit_price"
      return if @unbalance_prompt_queued
      return if after.nil?

      summary = @revision.bid_summary
      return if summary.nil? || summary.unbalance_rationale.present?

      balanced = record.balanced_unit_price
      return unless extreme_unbalance?(sold: after, balanced: balanced)

      label = record.owner_item_no.presence || record.description.presence || "item"
      @unbalance_prompt_queued = true
      @rationale_prompts << {
        kind: "bid_summary",
        id: summary.id,
        field: "unbalance_rationale",
        before: balanced && Bids::DecimalFormat.call(balanced),
        after: Bids::DecimalFormat.call(after),
        message: "Sold $/u >10% off balanced on #{label} " \
                 "(#{Bids::DecimalFormat.call(balanced)} → #{Bids::DecimalFormat.call(after)}). " \
                 "Optional unbalance rationale?"
      }
    end

    def extreme_unbalance?(sold:, balanced:)
      return false if sold.nil? || balanced.nil?

      bal = BigDecimal(balanced.to_s)
      return false if bal.zero?

      ((BigDecimal(sold.to_s) - bal).abs / bal.abs) > OVERRIDE_THRESHOLD
    end

    def significant_override?(before, after)
      return false if before.nil? || after.nil?

      old_d = BigDecimal(before.to_s)
      new_d = BigDecimal(after.to_s)
      return false if old_d.zero?

      ((new_d - old_d).abs / old_d.abs) > OVERRIDE_THRESHOLD
    end

    def find_record(kind, id)
      case kind
      when "bid_item"
        @revision.bid_items.find(id)
      when "activity"
        Activity.joins(:bid_item).where(bid_items: { bid_revision_id: @revision.id }).find(id)
      when "activity_resource"
        ActivityResource.joins(activity: :bid_item)
          .where(bid_items: { bid_revision_id: @revision.id }).find(id)
      when "bid_summary"
        summary = @revision.bid_summary
        raise ActiveRecord::RecordNotFound, "bid_summary missing" if summary.nil? || summary.id != id.to_i

        summary
      else
        raise ArgumentError, "unknown kind"
      end
    end

    def coerce(field, value)
      return ActiveModel::Type::Boolean.new.cast(value) if field == "use_standby"
      return value.to_s if field == "unbalance_rationale"
      return normalize_tags(value) if field == "rationale_tags"
      return value unless NUMERIC_FIELDS.include?(field)
      if value.nil? || value.to_s.strip.empty?
        return nil if %w[production_rate sold_unit_price lump_amount].include?(field)

        raise ArgumentError, "#{field.humanize} cannot be empty"
      end

      number = BigDecimal(value.to_s)
      raise ArgumentError, "Use a finite decimal" unless number.finite?
      raise ArgumentError, "Production must be positive" if field == "production_rate" && !number.positive?
      raise ArgumentError, "Lump sum cannot be negative" if field == "lump_amount" && number.negative?

      number
    end

    def normalize_tags(value)
      list = case value
      when Array then value
      when String then value.split(/[,;]/)
      else Array(value)
      end
      list.map { |t| t.to_s.strip.downcase.gsub(/\s+/, "_") }.reject(&:blank?).uniq
    end
  end
end
