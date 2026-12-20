# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Bids
  # Serializes BidItem -> Activity -> ActivityResource hierarchy for the Glide grid island.
  # All money/qty/rate values are strings (never JS Number / Ruby Float).
  class GridSerializer
    COLUMNS = [
      { id: "label", title: "Item / Activity / Resource", width: 320 },
      { id: "qty", title: "Qty", width: 100 },
      { id: "unit", title: "Unit", width: 70 },
      { id: "sold_unit_price", title: "Sold $/u", width: 100 },
      { id: "balanced_unit_price", title: "Balanced $/u", width: 110 },
      { id: "production_rate", title: "Prod rate", width: 100 },
      { id: "duration_hours", title: "Duration hrs", width: 100 },
      { id: "base_rate", title: "Rate", width: 110 },
      { id: "ownership_rate", title: "Own rate", width: 100 },
      { id: "operating_rate", title: "Op rate", width: 100 },
      { id: "standby_rate", title: "Standby", width: 100 },
      { id: "use_standby", title: "Use standby", width: 100 },
      { id: "utilization_factor", title: "Util", width: 80 },
      { id: "waste_pct", title: "Waste %", width: 80 },
      { id: "extended_cost", title: "Ext cost", width: 120 },
      { id: "direct_cost", title: "Direct", width: 120 },
      { id: "spread_allocation", title: "Spread", width: 100 },
      { id: "lineage", title: "Lineage", width: 130 },
      { id: "calc_mode", title: "Mode", width: 110 },
      { id: "rationale_note", title: "Rationale", width: 160 },
      { id: "rationale_tags", title: "Tags", width: 140 }
    ].freeze

    EDITABLE = {
      "bid_item" => %w[qty description unit sold_unit_price],
      "activity" => %w[qty description production_rate duration_hours calc_mode rationale_note rationale_tags],
      "activity_resource" => %w[
        qty base_rate utilization_factor waste_pct
        ownership_rate operating_rate standby_rate use_standby rationale_note rationale_tags
      ]
    }.freeze

    def self.call(bid_revision, user: Current.user, tenant: Current.tenant)
      new(bid_revision, user: user, tenant: tenant).as_json
    end

    def initialize(bid_revision, user: Current.user, tenant: Current.tenant)
      @revision = bid_revision
      @user = user
      @tenant = tenant || bid_revision.tenant
    end

    def as_json
      {
        revision_id: @revision.id,
        grid_version: @revision.grid_version,
        frozen: @revision.frozen?,
        status: @revision.status,
        columns: visible_columns,
        hidden_columns: hidden_column_ids,
        conditional_highlights: conditional_highlights,
        hotkeys: hotkeys,
        rows: rows,
        summary: summary_payload,
        awards: @revision.quotes.awarded.order(:id).map { |q|
          { id: q.id, vendor: q.vendor_name, amount: decimal_s(q.amount, 2) }
        },
        crews: @revision.kit_revision&.crews&.order(:code)&.as_json(only: %i[id code description]) || [],
        pricing: {
          spread_method: @revision.spread_method, bond_tiers: @revision.bond_tiers,
          markup_pct: decimal_s(@revision.markup_pct), tax_pct: decimal_s(@revision.tax_pct),
          profit_pct: decimal_s(@revision.profit_pct)
        },
        assemblies: assemblies_payload
      }
    end

    private

    def visible_columns
      hidden = hidden_column_ids
      COLUMNS.reject { |col| col[:id] != "label" && hidden.include?(col[:id]) }
    end

    def hidden_column_ids
      @hidden_column_ids ||= Array(workspace_settings["hidden_columns"]).map(&:to_s).uniq - [ "label" ]
    end

    def conditional_highlights
      @conditional_highlights ||= Array(workspace_settings["conditional_highlights"]).map { |h|
        h.is_a?(Hash) ? h.stringify_keys : h
      }
    end

    def hotkeys
      raw = workspace_settings["hotkeys"]
      return {} unless raw.is_a?(Hash)

      raw.stringify_keys.transform_values(&:to_s)
    end

    def workspace_settings
      @workspace_settings ||= begin
        return {} if @user.nil? || @tenant.nil?

        WorkspaceProfiles::Resolver.call(tenant: @tenant, user: @user).fetch("settings")
      end
    end

    def rows
      out = []
      @revision.bid_items.includes(activities: :activity_resources).order(:position, :id).each do |item|
        out << item_row(item)
        item.activities.sort_by { |a| [ a.position, a.id ] }.each do |activity|
          out << activity_row(activity, item)
          activity.activity_resources.sort_by { |r| [ r.position, r.id ] }.each do |ar|
            out << resource_row(ar, activity, item)
          end
        end
      end
      out
    end

    def item_row(item)
      {
        id: "bid_item:#{item.id}",
        kind: "bid_item",
        record_id: item.id,
        parent_id: nil,
        depth: 0,
        label: "#{item.owner_item_no} — #{item.description}",
        owner_item_no: item.owner_item_no,
        lump_amount: decimal_s(item.lump_amount, 2),
        item_type: item.item_type,
        description: item.description,
        qty: decimal_s(item.qty),
        unit: item.unit,
        production_rate: nil,
        duration_hours: nil,
        base_rate: nil,
        ownership_rate: nil,
        operating_rate: nil,
        standby_rate: nil,
        use_standby: nil,
        utilization_factor: nil,
        waste_pct: nil,
        extended_cost: nil,
        direct_cost: decimal_s(item.direct_cost, 2),
        spread_allocation: decimal_s(item.spread_allocation, 2),
        lineage: nil,
        calc_mode: item.item_type,
        sold_unit_price: item.sold_unit_price && decimal_s(item.sold_unit_price),
        balanced_unit_price: item.balanced_unit_price && decimal_s(item.balanced_unit_price),
        rationale_note: nil,
        rationale_tags: nil,
        editable: EDITABLE["bid_item"] + [ "owner_item_no", "item_type" ] + (item.indirect? && item.activities.empty? ? [ "lump_amount" ] : []),
        collapsed_by_default: false
      }
    end

    def activity_row(activity, item)
      {
        id: "activity:#{activity.id}",
        kind: "activity",
        record_id: activity.id,
        parent_id: "bid_item:#{item.id}",
        depth: 1,
        label: activity.description,
        description: activity.description,
        qty: decimal_s(activity.qty),
        unit: activity.unit,
        production_rate: activity.production_rate && decimal_s(activity.production_rate),
        duration_hours: activity.duration_hours && decimal_s(activity.duration_hours),
        base_rate: nil,
        ownership_rate: nil,
        operating_rate: nil,
        standby_rate: nil,
        use_standby: nil,
        utilization_factor: nil,
        waste_pct: nil,
        extended_cost: nil,
        direct_cost: decimal_s(activity.direct_cost, 2),
        spread_allocation: decimal_s(activity.spread_allocation, 2),
        lineage: nil,
        calc_mode: activity.calc_mode,
        sold_unit_price: nil,
        balanced_unit_price: nil,
        rationale_note: activity.rationale_note,
        rationale_tags: Array(activity.rationale_tags),
        editable: activity.calc_mode == "fixed_hours" ? EDITABLE["activity"] : EDITABLE["activity"] - [ "duration_hours" ],
        assembled_from_id: activity.assembled_from_id,
        kit_production_rate: kit_production_rate_for(activity)
      }
    end

    def kit_production_rate_for(activity)
      return nil if activity.assembled_from_id.blank?

      tmpl = assembly_activity_templates[activity.assembled_from_id]&.find { |t|
        t["description"].to_s == activity.description.to_s
      }
      rate = tmpl && tmpl["production_rate"]
      rate.present? ? decimal_s(rate) : nil
    end

    def assembly_activity_templates
      @assembly_activity_templates ||= begin
        kit = @revision.kit_revision
        if kit
          kit.assemblies.each_with_object({}) do |asm, memo|
            activities = Array(asm.structure["activities"] || asm.structure[:activities])
            memo[asm.id] = activities.map { |t| t.with_indifferent_access.stringify_keys }
          end
        else
          {}
        end
      end
    end

    def resource_row(ar, activity, item)
      {
        id: "activity_resource:#{ar.id}",
        kind: "activity_resource",
        record_id: ar.id,
        parent_id: "activity:#{activity.id}",
        depth: 2,
        label: "#{ar.resource_code} (#{ar.resource_class})",
        description: ar.resource_code,
        qty: decimal_s(ar.material? ? ar.qty_per_unit || ar.qty : ar.qty),
        unit: nil,
        production_rate: nil,
        duration_hours: nil,
        base_rate: decimal_s(effective_rate(ar)),
        ownership_rate: decimal_s(ar.ownership_rate),
        operating_rate: decimal_s(ar.operating_rate),
        standby_rate: decimal_s(ar.standby_rate),
        use_standby: ar.use_standby,
        extended_cost: decimal_s(ar.extended_cost, 2),
        direct_cost: nil,
        spread_allocation: nil,
        lineage: ar.rate_source_lineage,
        calc_mode: ar.resource_class,
        sold_unit_price: nil,
        balanced_unit_price: nil,
        utilization_factor: decimal_s(ar.utilization_factor),
        waste_pct: decimal_s(ar.waste_pct),
        rationale_note: ar.rationale_note,
        rationale_tags: Array(ar.rationale_tags),
        editable: resource_fields(ar),
        bid_item_id: item.id
      }
    end

    def resource_fields(ar)
      fields = EDITABLE.fetch("activity_resource")
      return fields - [ "base_rate" ] if ar.equipment?

      fields -= %w[ownership_rate operating_rate standby_rate use_standby]
      fields - (ar.material? ? [ "utilization_factor" ] : [ "waste_pct" ])
    end

    def effective_rate(ar)
      if ar.equipment?
        if ar.use_standby
          ar.standby_rate
        else
          BigDecimal(ar.ownership_rate.to_s) + BigDecimal(ar.operating_rate.to_s)
        end
      else
        ar.base_rate
      end
    end

    def summary_payload
      s = @revision.bid_summary
      return nil unless s

      {
        direct_cost: decimal_s(s.direct_cost, 2),
        indirect_cost: decimal_s(s.indirect_cost, 2),
        markup_total: decimal_s(s.markup_total, 2),
        profit_total: decimal_s(s.profit_total, 2),
        tax_cost: decimal_s(s.tax_cost, 2),
        bond_cost: decimal_s(s.bond_cost, 2),
        unbalanced_adjustments: decimal_s(s.unbalanced_adjustments, 2),
        total_bid_price: decimal_s(s.total_bid_price, 2),
        margin_pct: s.margin_pct && decimal_s(s.margin_pct)
      }
    end

    def assemblies_payload
      kit = @revision.kit_revision
      return [] unless kit

      kit.assemblies.order(:code).map do |asm|
        { id: asm.id, code: asm.code, description: asm.description }
      end
    end

    def decimal_s(value, scale = 4)
      Bids::DecimalFormat.call(value, scale)
    end
  end
end
