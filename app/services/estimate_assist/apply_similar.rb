# frozen_string_literal: true

module EstimateAssist
  # Applies a draft_from_similar suggestion onto a draft BidRevision.
  # Prefers live source BidItem (tenant-scoped) over the JSON snapshot for full fidelity.
  class ApplySimilar
    def self.call!(run:, suggestion_index:, by:, bid_item_id: nil)
      new(run, suggestion_index, by, bid_item_id).call!
    end

    def initialize(run, suggestion_index, by, bid_item_id)
      @run = run
      @index = suggestion_index.to_i
      @by = by
      @bid_item_id = bid_item_id
      @revision = run.bid_revision
    end

    def call!
      raise ArgumentError, "run must be draft_from_similar" unless @run.run_type == "draft_from_similar"
      raise ArgumentError, "run must be completed" unless @run.completed?

      prev_tenant = Current.tenant
      Current.tenant = @run.tenant
      @revision = BidRevision.unscoped_for_tenant(@run.tenant).find(@run.bid_revision_id)
      raise Bids::FrozenError, "revision is frozen" if @revision.frozen_at.present?

      suggestion = Array(@run.suggestions)[@index]
      raise ArgumentError, "suggestion not found" if suggestion.blank?
      raise ArgumentError, "suggestion already applied" if suggestion["applied_at"].present?
      raise ArgumentError, "not a structure suggestion" unless suggestion["code"] == "suggested_structure"

      BidRevision.transaction do
        item = resolve_target_item!(suggestion)
        source = find_source_item(suggestion)
        if source
          copy_from_source!(item, source)
        else
          copy_from_snapshot!(item, suggestion)
        end
        @revision.recalculate!

        mark_applied!(suggestion, item)
        AuditEvent.record!(
          action: "estimate_assist_run.suggestion_applied",
          auditable: @run,
          user: @by,
          payload: {
            suggestion_index: @index,
            bid_item_id: item.id,
            from_bid_item_id: suggestion["from_bid_item_id"]
          }
        )
        item
      end
    ensure
      Current.tenant = prev_tenant
    end

    private

    def resolve_target_item!(suggestion)
      if @bid_item_id.present?
        item = @revision.bid_items.find(@bid_item_id)
        raise ArgumentError, "target item must be direct" unless item.direct?

        return item
      end

      next_no = (@revision.bid_items.maximum(:position).to_i + 1).to_s
      @revision.bid_items.create!(
        tenant: @revision.tenant,
        owner_item_no: suggestion["owner_item_no"].presence || "ASSIST-#{next_no}",
        description: suggestion["description"].presence || "Assist-inserted item",
        qty: "1.0000",
        unit: "EA",
        item_type: "direct",
        position: @revision.bid_items.maximum(:position).to_i + 1
      )
    end

    def find_source_item(suggestion)
      id = suggestion["from_bid_item_id"]
      return nil if id.blank?

      BidItem.unscoped_for_tenant(@revision.tenant)
        .includes(activities: :activity_resources)
        .find_by(id: id)
    end

    def copy_from_source!(target_item, source)
      base_pos = target_item.activities.maximum(:position).to_i + 1
      source.activities.sort_by { |a| [ a.position, a.id ] }.each_with_index do |src, idx|
        activity = target_item.activities.create!(
          tenant: @revision.tenant,
          key: src.key.presence || "assist_#{idx}",
          description: src.description,
          qty: target_item.qty,
          unit: src.unit,
          calc_mode: src.calc_mode,
          production_rate: src.production_rate,
          production_unit: src.production_unit,
          fleet_qty: src.fleet_qty,
          shift_calendar_key: src.shift_calendar_key,
          materials_lump: src.materials_lump,
          position: base_pos + idx,
          rationale_note: "Applied from EstimateAssist similar item ##{source.id}",
          rationale_tags: [ "estimate_assist", "draft_from_similar" ]
        )
        src.activity_resources.sort_by { |ar| [ ar.position, ar.id ] }.each_with_index do |src_ar, ridx|
          create_resource!(activity, src_ar, ridx)
        end
      end
    end

    def copy_from_snapshot!(target_item, suggestion)
      base_pos = target_item.activities.maximum(:position).to_i + 1
      Array(suggestion["suggested_activities"]).each_with_index do |tmpl, idx|
        tmpl = tmpl.with_indifferent_access
        activity = target_item.activities.create!(
          tenant: @revision.tenant,
          key: tmpl[:key].presence || "assist_#{idx}",
          description: tmpl.fetch(:description),
          qty: target_item.qty,
          unit: tmpl[:unit].presence || target_item.unit,
          calc_mode: tmpl[:calc_mode].presence || "production",
          production_rate: tmpl[:production_rate],
          production_unit: tmpl[:production_unit],
          shift_calendar_key: tmpl[:shift_calendar_key],
          position: base_pos + idx,
          rationale_note: "Applied from EstimateAssist snapshot",
          rationale_tags: [ "estimate_assist", "draft_from_similar" ]
        )
        Array(tmpl[:resources]).each_with_index do |res_tmpl, ridx|
          res_tmpl = res_tmpl.with_indifferent_access
          kit_res = @revision.kit_revision&.resources&.find_by(code: res_tmpl[:resource_code])
          activity.activity_resources.create!(
            tenant: @revision.tenant,
            resource: kit_res,
            resource_code: res_tmpl.fetch(:resource_code),
            resource_class: kit_res&.resource_class || "other",
            qty: res_tmpl[:qty].presence || "1.0",
            utilization_factor: "1.0",
            base_rate: kit_res&.base_rate || "0",
            ownership_rate: kit_res&.ownership_rate || "0",
            operating_rate: kit_res&.operating_rate || "0",
            standby_rate: kit_res&.standby_rate || "0",
            rate_source_lineage: kit_res ? "pinned_kit" : "bid_override",
            position: ridx
          )
        end
      end
    end

    def create_resource!(activity, src_ar, position)
      kit_res = @revision.kit_revision&.resources&.find_by(code: src_ar.resource_code)
      rates_from_kit = kit_res && src_ar.rate_source_lineage == "pinned_kit"

      activity.activity_resources.create!(
        tenant: @revision.tenant,
        resource: kit_res || src_ar.resource,
        resource_code: src_ar.resource_code,
        resource_class: kit_res&.resource_class || src_ar.resource_class,
        qty: src_ar.qty,
        utilization_factor: src_ar.utilization_factor,
        waste_pct: src_ar.waste_pct,
        qty_per_unit: src_ar.qty_per_unit,
        base_rate: rates_from_kit ? kit_res.base_rate : src_ar.base_rate,
        ownership_rate: rates_from_kit ? kit_res.ownership_rate : src_ar.ownership_rate,
        operating_rate: rates_from_kit ? kit_res.operating_rate : src_ar.operating_rate,
        standby_rate: rates_from_kit ? kit_res.standby_rate : src_ar.standby_rate,
        use_standby: src_ar.use_standby,
        rate_source_lineage: rates_from_kit ? "pinned_kit" : src_ar.rate_source_lineage,
        position: position
      )
    end

    def mark_applied!(suggestion, item)
      suggestions = Array(@run.suggestions).map(&:dup)
      row = suggestions[@index]
      row["applied_at"] = Time.current.iso8601
      row["applied_to_bid_item_id"] = item.id
      row["applied_by_user_id"] = @by.id
      @run.update!(suggestions: suggestions)
    end
  end
end
