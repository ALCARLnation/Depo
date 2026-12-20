# frozen_string_literal: true

module Bids
  # Duplicates an Activity (and its ActivityResources) under the same BidItem, then recalculates.
  # Used by grid hotkeys (e.g. Ctrl+D → duplicate). Does not touch Calc formulas or goldens.
  class ActivityDuplicator
    def self.call!(bid_revision:, activity_id:)
      new(bid_revision, activity_id).call!
    end

    def initialize(bid_revision, activity_id)
      @revision = bid_revision
      @activity_id = activity_id
    end

    def call!
      @revision.with_lock(requires_new: true) { perform_locked! }
    end

    private

    def perform_locked!
      raise Bids::FrozenError, "revision is frozen" if @revision.frozen?

      source = Activity.unscoped_for_tenant(@revision.tenant)
        .includes(:activity_resources)
        .joins(:bid_item)
        .where(bid_items: { bid_revision_id: @revision.id })
        .find(@activity_id)

      BidRevision.transaction do
        copy = duplicate_activity!(source)
        source.activity_resources.sort_by { |ar| [ ar.position, ar.id ] }.each_with_index do |src_ar, idx|
          duplicate_resource!(copy, src_ar, idx)
        end
        @revision.recalculate!
        copy
      end

      GridSerializer.call(@revision.reload)
    end

    def duplicate_activity!(source)
      item = source.bid_item
      next_pos = item.activities.maximum(:position).to_i + 1
      key_base = source.key.presence || "activity"
      item.activities.create!(
        tenant: @revision.tenant,
        key: "#{key_base}_copy_#{next_pos}",
        description: "#{source.description} (copy)",
        qty: source.qty,
        unit: source.unit,
        calc_mode: source.calc_mode,
        production_rate: source.production_rate,
        production_unit: source.production_unit,
        duration_hours: source.duration_hours,
        fleet_qty: source.fleet_qty,
        shift_calendar_key: source.shift_calendar_key,
        materials_lump: source.materials_lump,
        assembled_from_id: source.assembled_from_id,
        position: next_pos,
        rationale_note: source.rationale_note,
        rationale_tags: Array(source.rationale_tags)
      )
    end

    def duplicate_resource!(activity, src_ar, position)
      activity.activity_resources.create!(
        tenant: @revision.tenant,
        resource_id: src_ar.resource_id,
        resource_code: src_ar.resource_code,
        resource_class: src_ar.resource_class,
        qty: src_ar.qty,
        utilization_factor: src_ar.utilization_factor,
        waste_pct: src_ar.waste_pct,
        qty_per_unit: src_ar.qty_per_unit,
        base_rate: src_ar.base_rate,
        ownership_rate: src_ar.ownership_rate,
        operating_rate: src_ar.operating_rate,
        standby_rate: src_ar.standby_rate,
        use_standby: src_ar.use_standby,
        rate_source_lineage: src_ar.rate_source_lineage,
        rationale_note: src_ar.rationale_note,
        rationale_tags: Array(src_ar.rationale_tags),
        position: position
      )
    end
  end
end
