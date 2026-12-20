# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Bids
  # Copies an Assembly from the pinned kit into a BidItem as independent Activity/ActivityResource rows.
  class AssemblyInserter
    def self.call!(bid_revision:, bid_item:, assembly:)
      new(bid_revision, bid_item, assembly).call!
    end

    def initialize(bid_revision, bid_item, assembly)
      @revision = bid_revision
      @item = bid_item
      @assembly = assembly
    end

    def call!
      @revision.with_lock(requires_new: true) { perform_locked! }
    end

    private

    def perform_locked!
      raise Bids::FrozenError, "revision is frozen" if @revision.frozen?
      raise ArgumentError, "assembly kit mismatch" unless @assembly.kit_revision_id == @revision.kit_revision_id

      BidRevision.transaction do
        activities = Array(@assembly.structure["activities"] || @assembly.structure[:activities])
        base_pos = @item.activities.maximum(:position).to_i + 1

        activities.each_with_index do |tmpl, idx|
          create_activity_from_template!(tmpl.with_indifferent_access, base_pos + idx)
        end

        @revision.recalculate!
      end

      GridSerializer.call(@revision.reload)
    end

    def create_activity_from_template!(tmpl, position)
      kit = @revision.kit_revision
      crew = tmpl[:crew_code].present? ? kit.crews.find_by(code: tmpl[:crew_code]) : nil
      shift_key = tmpl[:shift_calendar_code].presence ||
                  crew&.default_shift_calendar&.code ||
                  kit.shift_calendars.order(:id).first&.code

      activity = @item.activities.create!(
        tenant: @revision.tenant,
        description: tmpl.fetch(:description),
        qty: @item.qty,
        unit: @item.unit,
        calc_mode: tmpl.fetch(:calc_mode, "production"),
        production_rate: tmpl[:production_rate],
        production_unit: tmpl[:production_unit],
        shift_calendar_key: shift_key,
        assembled_from_id: @assembly.id,
        position: position
      )

      if crew
        crew.crew_members.includes(:resource).each_with_index do |member, midx|
          res = member.resource
          activity.activity_resources.create!(
            tenant: @revision.tenant,
            resource: res,
            resource_code: res.code,
            resource_class: res.resource_class,
            qty: member.qty,
            utilization_factor: member.utilization_factor,
            base_rate: res.base_rate,
            ownership_rate: res.ownership_rate,
            operating_rate: res.operating_rate,
            standby_rate: res.standby_rate,
            rate_source_lineage: "pinned_kit",
            position: midx
          )
        end
      end

      Array(tmpl[:materials]).each_with_index do |mat, midx|
        mat = mat.with_indifferent_access
        res = kit.resources.find_by!(code: mat.fetch(:resource_code))
        activity.activity_resources.create!(
          tenant: @revision.tenant,
          resource: res,
          resource_code: res.code,
          resource_class: res.resource_class,
          qty: "1.0",
          qty_per_unit: mat[:qty_per_unit],
          utilization_factor: "1.0",
          waste_pct: mat[:waste_pct] || "0.0",
          base_rate: res.base_rate,
          rate_source_lineage: "pinned_kit",
          position: activity.activity_resources.count + midx
        )
      end

      activity
    end
  end
end
