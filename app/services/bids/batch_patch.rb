# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Bids
  # Applies a batch of grid cell patches, recalculates via Calc::Engine, returns refreshed grid JSON.
  class BatchPatch
    ALLOWED = {
      "bid_item" => %w[qty description unit sold_unit_price],
      "activity" => %w[qty description production_rate calc_mode rationale_note],
      "activity_resource" => %w[
        qty base_rate utilization_factor waste_pct
        ownership_rate operating_rate standby_rate use_standby rationale_note
      ]
    }.freeze

    NUMERIC_FIELDS = %w[
      qty production_rate base_rate utilization_factor waste_pct sold_unit_price
      ownership_rate operating_rate standby_rate
    ].freeze

    RATE_FIELDS = %w[base_rate ownership_rate operating_rate standby_rate].freeze


    def self.call!(bid_revision:, patches:)
      new(bid_revision, patches).call!
    end

    def initialize(bid_revision, patches)
      @revision = bid_revision
      @patches = Array(patches)
    end

    def call!
      raise Bids::FrozenError, "revision is frozen" if @revision.frozen?

      BidRevision.transaction do
        @patches.each { |patch| apply_one!(patch) }
        @revision.recalculate!
      end

      GridSerializer.call(@revision.reload)
    end

    private

    def apply_one!(patch)
      kind = patch.fetch("kind").to_s
      record_id = patch.fetch("id")
      field = patch.fetch("field").to_s
      value = patch["value"]

      allowed = ALLOWED[kind]
      raise ArgumentError, "unknown kind #{kind}" unless allowed
      raise ArgumentError, "field #{field} not editable on #{kind}" unless allowed.include?(field)

      record = find_record(kind, record_id)
      attrs = { field => coerce(field, value) }

      if kind == "activity_resource" && RATE_FIELDS.include?(field)
        attrs["rate_source_lineage"] = "activity_override"
      end

      record.update!(attrs)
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
      else
        raise ArgumentError, "unknown kind"
      end
    end

    def coerce(field, value)
      return ActiveModel::Type::Boolean.new.cast(value) if field == "use_standby"
      return value unless NUMERIC_FIELDS.include?(field)
      return nil if value.nil? || value.to_s.strip.empty?

      BigDecimal(value.to_s)
    end
  end

  class FrozenError < StandardError; end
end
