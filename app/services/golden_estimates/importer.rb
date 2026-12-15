# frozen_string_literal: true

require "yaml"

module GoldenEstimates
  # Builds a BidRevision from a golden fixture YAML for Calc::Engine bit-for-bit gates.
  class Importer
    def self.import!(path, tenant:)
      new(path, tenant).import!
    end

    def initialize(path, tenant)
      @path = path
      @tenant = tenant
      @data = YAML.load_file(path)
    end

    def import!
      Current.tenant = @tenant
      assumptions = @data.fetch("assumptions")
      resources = @data.fetch("resources")

      bid = Bid.create!(
        tenant: @tenant,
        name: @data.fetch("name"),
        project_code: @data.fetch("id"),
        status: "open"
      )

      revision = bid.bid_revisions.create!(
        tenant: @tenant,
        revision_number: 1,
        status: "draft",
        markup_pct: assumptions.fetch("markup_pct"),
        spread_method: assumptions.fetch("spread_method"),
        burden_snapshot: assumptions.fetch("burden"),
        bond_tiers: assumptions.fetch("bond_tiers"),
        shift_calendars: assumptions.fetch("shift_calendars")
      )

      @data.fetch("bid_items").each_with_index do |item_data, item_idx|
        item = revision.bid_items.create!(
          tenant: @tenant,
          owner_item_no: item_data.fetch("owner_item_no").to_s,
          description: item_data.fetch("description"),
          qty: item_data.fetch("qty"),
          unit: item_data.fetch("unit"),
          item_type: item_data.fetch("item_type"),
          lump_amount: item_data["lump_amount"],
          position: item_idx
        )

        Array(item_data["activities"]).each_with_index do |act_data, act_idx|
          create_activity!(item, act_data, resources, act_idx)
        end

        if item_data["standby"]
          standby = item_data["standby"]
          res = resources.fetch(standby.fetch("resource"))
          activity = item.activities.create!(
            tenant: @tenant,
            key: "standby_#{standby.fetch('resource')}",
            description: "#{item.description} standby",
            qty: standby.fetch("hours"),
            unit: "HR",
            calc_mode: "fixed_hours",
            duration_hours: standby.fetch("hours"),
            shift_calendar_key: assumptions.fetch("shift_calendars").keys.first,
            position: 0
          )
          activity.activity_resources.create!(
            tenant: @tenant,
            resource_code: standby.fetch("resource"),
            resource_class: res.fetch("class"),
            qty: "1.0",
            utilization_factor: "1.0",
            ownership_rate: "0.0",
            operating_rate: "0.0",
            standby_rate: standby.fetch("rate"),
            use_standby: true,
            rate_source_lineage: "bid_override",
            position: 0
          )
        end
      end

      revision
    end

    private

    def create_activity!(item, act_data, resources, position)
      activity = item.activities.create!(
        tenant: @tenant,
        key: act_data["key"],
        description: act_data["description"] || act_data.fetch("key"),
        qty: act_data["qty"] || item.qty,
        unit: act_data["unit"] || item.unit,
        calc_mode: act_data.fetch("calc_mode"),
        production_rate: act_data["production_rate"],
        production_unit: act_data["production_unit"],
        fleet_qty: act_data["fleet_qty"],
        duration_hours: act_data["duration_hours"] || "0",
        shift_calendar_key: act_data["shift_calendar"],
        materials_lump: act_data["materials_lump"],
        position: position
      )

      Array(act_data["crew"]).each_with_index do |member, idx|
        res_key = member.fetch("resource")
        res = resources.fetch(res_key)
        attrs = {
          tenant: @tenant,
          resource_code: res_key,
          resource_class: res.fetch("class"),
          qty: member.fetch("qty"),
          utilization_factor: member.fetch("utilization_factor"),
          rate_source_lineage: "bid_override",
          position: idx
        }
        case res["class"]
        when "labor"
          attrs[:base_rate] = res.fetch("base_rate")
        when "equipment"
          attrs[:ownership_rate] = res["ownership_rate"] || "0"
          attrs[:operating_rate] = res["operating_rate"] || "0"
          attrs[:standby_rate] = res["standby_rate"] || "0"
          attrs[:base_rate] = res["combined_rate"] || "0"
        else
          attrs[:base_rate] = res["base_rate"] || "0"
        end
        activity.activity_resources.create!(attrs)
      end

      Array(act_data["materials"]).each_with_index do |mat, idx|
        res_key = mat.fetch("resource")
        res = resources.fetch(res_key)
        activity.activity_resources.create!(
          tenant: @tenant,
          resource_code: res_key,
          resource_class: res.fetch("class"),
          qty: "1.0",
          qty_per_unit: mat.fetch("qty_per_unit"),
          utilization_factor: "1.0",
          base_rate: res.fetch("base_rate"),
          rate_source_lineage: "bid_override",
          position: 100 + idx
        )
      end

      activity
    end
  end
end
