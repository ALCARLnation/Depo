# frozen_string_literal: true

module Seeds
  class DefaultCivilKit
    def self.seed!(tenant:, published_by:)
      new(tenant, published_by).call
    end

    def initialize(tenant, published_by)
      @tenant = tenant
      @published_by = published_by
    end

    def call
      Current.tenant = @tenant

      kit = KitRevision.create!(
        tenant: @tenant,
        version: KitRevision.next_version_for(@tenant),
        status: "draft",
        label: "Default Civil Kit"
      )

      burden = kit.burden_tables.create!(
        tenant: @tenant,
        code: "STD-UNION",
        description: "Standard union burden",
        payroll_tax_pct: "0.0765",
        workers_comp_pct: "0.0850",
        union_fringe_per_hr: "4.2500",
        ot_multiplier: "1.5000",
        dt_multiplier: "2.0000"
      )

      shift8 = kit.shift_calendars.create!(
        tenant: @tenant, code: "DAY-8", description: "8-hour day",
        default_shift_hrs: "8.0", st_hrs_per_shift: "8.0", ot_hrs_per_shift: "0.0", days_per_week: 5
      )
      shift10 = kit.shift_calendars.create!(
        tenant: @tenant, code: "DAY-10", description: "10-hour day with OT",
        default_shift_hrs: "10.0", st_hrs_per_shift: "8.0", ot_hrs_per_shift: "2.0", days_per_week: 5
      )

      {
        "LAB-01" => [ "Laborer", "labor", "HR", "28.5000" ],
        "OP-01" => [ "Equipment Operator", "labor", "HR", "42.7500" ],
        "FIN-01" => [ "Concrete Finisher", "labor", "HR", "38.0000" ],
        "EX-336" => [ "Excavator 336-class", "equipment", "HR", "0.0000" ],
        "DZ-01" => [ "Dozer D6", "equipment", "HR", "0.0000" ],
        "TRK-01" => [ "Dump Truck", "equipment", "HR", "0.0000" ],
        "RCP-18" => [ "18\" RCP", "material", "LF", "68.5000" ],
        "RCP-24" => [ "24\" RCP", "material", "LF", "112.0000" ],
        "AGG-BASE" => [ "Aggregate Base", "material", "TON", "28.5000" ],
        "HMA" => [ "Hot Mix Asphalt", "material", "TON", "95.0000" ],
        "CONC" => [ "Ready-Mix Concrete", "material", "CY", "145.0000" ]
      }.each do |code, (desc, klass, unit, rate)|
        attrs = {
          tenant: @tenant, code: code, description: desc, resource_class: klass, unit: unit,
          base_rate: rate, burden_table: (klass == "labor" ? burden : nil)
        }
        if klass == "equipment"
          case code
          when "EX-336"
            attrs.merge!(ownership_rate: "85.0000", operating_rate: "55.0000", standby_rate: "40.0000")
          when "DZ-01"
            attrs.merge!(ownership_rate: "95.0000", operating_rate: "60.0000", standby_rate: "45.0000")
          when "TRK-01"
            attrs.merge!(ownership_rate: "55.0000", operating_rate: "40.0000", standby_rate: "28.0000")
          end
        end
        kit.resources.create!(attrs)
      end

      [
        [ "203", "Mass Excavation", "labor" ],
        [ "304", "Aggregate Base", "material" ],
        [ "403", "Asphalt Paving", "material" ],
        [ "603", "Storm Drain / Culvert", "material" ],
        [ "609", "Curb & Gutter", "material" ],
        [ "GC", "General Conditions", "other" ]
      ].each do |code, desc, klass|
        kit.cost_codes.create!(tenant: @tenant, code: code, description: desc, cost_class: klass)
      end

      excavate = kit.crews.create!(
        tenant: @tenant, code: "CREW-EX", description: "Mass excavate crew",
        default_shift_calendar: shift10
      )
      excavate.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "OP-01"), qty: "2.0", utilization_factor: "1.0")
      excavate.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "LAB-01"), qty: "2.0", utilization_factor: "1.0")
      excavate.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "EX-336"), qty: "1.0", utilization_factor: "1.0")
      excavate.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "DZ-01"), qty: "1.0", utilization_factor: "1.0")

      pipe = kit.crews.create!(
        tenant: @tenant, code: "CREW-PIPE", description: "Storm pipe crew",
        default_shift_calendar: shift10
      )
      pipe.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "OP-01"), qty: "1.0", utilization_factor: "1.0")
      pipe.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "LAB-01"), qty: "2.0", utilization_factor: "1.0")
      pipe.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "EX-336"), qty: "1.0", utilization_factor: "1.0")

      curb = kit.crews.create!(
        tenant: @tenant, code: "CREW-CURB", description: "Curb & gutter crew",
        default_shift_calendar: shift10
      )
      curb.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "FIN-01"), qty: "2.0", utilization_factor: "1.0")
      curb.crew_members.create!(tenant: @tenant, resource: kit.resources.find_by!(code: "LAB-01"), qty: "3.0", utilization_factor: "1.0")

      kit.assemblies.create!(
        tenant: @tenant,
        code: "ASM-MASS-EX",
        description: "Mass excavation assembly",
        structure: {
          "activities" => [
            { "description" => "Mass excavate", "calc_mode" => "production", "production_unit" => "units_per_hr",
              "production_rate" => "150.0000", "crew_code" => "CREW-EX", "shift_calendar_code" => "DAY-10" }
          ]
        }
      )
      kit.assemblies.create!(
        tenant: @tenant,
        code: "ASM-RCP-18",
        description: "18\" RCP storm drain",
        structure: {
          "activities" => [
            { "description" => "Install 18\" RCP", "calc_mode" => "production", "production_unit" => "units_per_hr",
              "production_rate" => "24.0000", "crew_code" => "CREW-PIPE", "shift_calendar_code" => "DAY-10",
              "materials" => [ { "resource_code" => "RCP-18", "qty_per_unit" => "1.0000" } ] }
          ]
        }
      )
      kit.assemblies.create!(
        tenant: @tenant,
        code: "ASM-CURB-6",
        description: "6\" curb & gutter",
        structure: {
          "activities" => [
            { "description" => "Place curb & gutter", "calc_mode" => "production", "production_unit" => "units_per_hr",
              "production_rate" => "60.0000", "crew_code" => "CREW-CURB", "shift_calendar_code" => "DAY-10",
              "materials" => [ { "resource_code" => "CONC", "qty_per_unit" => "0.0450" } ] }
          ]
        }
      )
      kit.assemblies.create!(
        tenant: @tenant,
        code: "ASM-PAVE",
        description: "Aggregate base + asphalt paving",
        structure: {
          "activities" => [
            { "description" => "Place aggregate base", "calc_mode" => "production", "production_rate" => "90.0000",
              "production_unit" => "units_per_hr", "shift_calendar_code" => "DAY-8",
              "materials" => [ { "resource_code" => "AGG-BASE", "qty_per_unit" => "0.0750" } ] },
            { "description" => "Pave HMA", "calc_mode" => "production", "production_rate" => "120.0000",
              "production_unit" => "units_per_hr", "shift_calendar_code" => "DAY-8",
              "materials" => [ { "resource_code" => "HMA", "qty_per_unit" => "0.1650" } ] }
          ]
        }
      )

      kit.formula_rules.create!(
        tenant: @tenant, code: "BOND-TIERED", rule_type: "bond",
        description: "Tiered bond schedule",
        expression: "bond_tier(total, 500000, 0.012, 2500000, 0.0085, 0.0065)"
      )
      kit.formula_rules.create!(
        tenant: @tenant, code: "MARKUP-STD", rule_type: "markup",
        description: "Standard markup on direct+indirect",
        expression: "(direct_cost + indirect_cost) * markup_pct"
      )

      kit.proposal_templates.create!(
        tenant: @tenant,
        code: "PROP-STD",
        name: "Standard Civil Proposal",
        template_version: 1,
        body_html: <<~HTML
          <h1>{{ company_name }} — Bid Proposal</h1>
          <p>Project: {{ project_name }}</p>
          <p>Total Bid: {{ total_bid_price }}</p>
          <h2>Inclusions</h2>
          <p>{{ inclusions }}</p>
          <h2>Exclusions</h2>
          <p>{{ exclusions }}</p>
        HTML
      )

      # silence unused var warning for shift8 used as default calendar catalog entry
      shift8
      kit.publish!(by: @published_by)
      kit
    end
  end
end
