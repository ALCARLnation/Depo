# frozen_string_literal: true

require "rails_helper"

RSpec.describe Calc::Engine, "golden_estimates bit-for-bit gate" do
  def golden_fixture_dir
    Rails.root.join("spec/fixtures/golden_estimates")
  end

  def d(value) = BigDecimal(value.to_s)

  shared_examples "matches golden fixture" do |fixture_name|
    it "recalculates #{fixture_name} bit-for-bit" do
      tenant = create_tenant!(slug: "golden-#{fixture_name.tr('_', '-')[0, 40]}")
      path = golden_fixture_dir.join("#{fixture_name}.yml")
      expected = YAML.load_file(path).fetch("expected")

      revision = as_tenant(tenant) do
        GoldenEstimates::Importer.import!(path, tenant: tenant)
      end

      as_tenant(tenant) do
        summary = Calc::Engine.recalculate!(revision)

        expect(summary.direct_cost).to eq(d(expected.fetch("direct_cost")))
        expect(summary.indirect_cost).to eq(d(expected.fetch("indirect_cost")))
        expect(summary.markup_total).to eq(d(expected.fetch("markup_total")))
        expect(summary.subtotal_pre_bond).to eq(d(expected.fetch("subtotal_pre_bond")))
        expect(summary.bond_cost).to eq(d(expected.fetch("bond_cost")))
        expect(summary.total_bid_price).to eq(d(expected.fetch("total_bid_price")))

        expected.fetch("activities").each do |key, exp|
          activity = Activity.find_by!(key: key)
          expect(activity.duration_hours).to eq(d(exp.fetch("duration_hours"))), "#{key} duration"
          expect(activity.st_hours).to eq(d(exp.fetch("st_hours"))), "#{key} st"
          expect(activity.ot_hours).to eq(d(exp.fetch("ot_hours"))), "#{key} ot"
          expect(activity.labor_cost).to eq(d(exp.fetch("labor_cost"))), "#{key} labor"
          if exp.key?("equipment_cost")
            expect(activity.equipment_cost).to eq(d(exp.fetch("equipment_cost"))), "#{key} equipment"
          end
          if exp.key?("material_cost")
            expect(activity.material_cost).to eq(d(exp.fetch("material_cost"))), "#{key} material"
          end
          expect(activity.direct_cost).to eq(d(exp.fetch("direct_cost"))), "#{key} direct"
          expect(activity.spread_allocation).to eq(d(exp.fetch("spread_allocation"))), "#{key} spread"
        end

        # Bond schedule consistency
        expect(Calc::Bond.bond_on_total(summary.total_bid_price, revision.bond_tiers)).to eq(summary.bond_cost)
      end
    end
  end

  include_examples "matches golden fixture", "dot_culvert_storm_drain"
  include_examples "matches golden fixture", "mass_earthwork_haul_spread"
  include_examples "matches golden fixture", "curb_gutter_paving"
end
