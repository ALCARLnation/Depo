# frozen_string_literal: true

require "rails_helper"
require "yaml"

RSpec.describe "golden_estimates fixtures" do
  def golden_fixture_dir
    Rails.root.join("spec/fixtures/golden_estimates")
  end

  def load_fixture(name)
    path = golden_fixture_dir.join("#{name}.yml")
    YAML.load_file(path)
  end

  shared_examples "internally consistent golden estimate" do |fixture_id|
    subject(:fixture) { load_fixture(fixture_id) }

    let(:expected) { fixture.fetch("expected") }
    let(:assumptions) { fixture.fetch("assumptions") }
    let(:burden) { assumptions.fetch("burden") }

    it "contains no Float values (money/qty/rates are decimal strings)" do
      expect { GoldenEstimateMath.assert_no_floats!(fixture) }.not_to raise_error
    end

    it "has required rollup keys as BigDecimal-parseable strings" do
      %w[direct_cost indirect_cost markup_total subtotal_pre_bond bond_cost total_bid_price].each do |key|
        value = expected.fetch(key)
        expect(value).to be_a(String)
        expect(GoldenEstimateMath.d(value)).to be_a(BigDecimal)
      end
    end

    it "sums activity direct costs to expected direct_cost" do
      sum = expected.fetch("activities").values.sum { |a| GoldenEstimateMath.d(a.fetch("direct_cost")) }.round(2)
      expect(sum).to eq(GoldenEstimateMath.d(expected.fetch("direct_cost")))
    end

    it "sums spread allocations to expected indirect_cost" do
      sum = expected.fetch("activities").values.sum { |a| GoldenEstimateMath.d(a.fetch("spread_allocation")) }.round(2)
      expect(sum).to eq(GoldenEstimateMath.d(expected.fetch("indirect_cost")))
    end

    it "matches markup_pct on direct + indirect" do
      base = (
        GoldenEstimateMath.d(expected.fetch("direct_cost")) +
        GoldenEstimateMath.d(expected.fetch("indirect_cost"))
      ).round(2)
      markup = (base * GoldenEstimateMath.d(assumptions.fetch("markup_pct"))).round(2)
      expect(markup).to eq(GoldenEstimateMath.d(expected.fetch("markup_total")))
    end

    it "matches subtotal_pre_bond = direct + indirect + markup" do
      recomputed = (
        GoldenEstimateMath.d(expected.fetch("direct_cost")) +
        GoldenEstimateMath.d(expected.fetch("indirect_cost")) +
        GoldenEstimateMath.d(expected.fetch("markup_total"))
      ).round(2)
      expect(recomputed).to eq(GoldenEstimateMath.d(expected.fetch("subtotal_pre_bond")))
    end

    it "solves tiered circular bond algebraically" do
      pre = GoldenEstimateMath.d(expected.fetch("subtotal_pre_bond"))
      total = GoldenEstimateMath.solve_total_with_bond(pre)
      bond = (total - pre).round(2)

      expect(total).to eq(GoldenEstimateMath.d(expected.fetch("total_bid_price")))
      expect(bond).to eq(GoldenEstimateMath.d(expected.fetch("bond_cost")))
      expect(GoldenEstimateMath.bond_on_total(total)).to eq(bond)
      expect((pre + bond).round(2)).to eq(total)
    end

    it "splits documented ST/OT hours consistently with shift calendars" do
      calendars = assumptions.fetch("shift_calendars")
      expected.fetch("activities").each do |key, act|
        # Find matching activity definition for shift calendar
        activity_def = fixture.fetch("bid_items").flat_map { |i| i["activities"] || [] }.find { |a| a && a["key"] == key }
        next unless activity_def && activity_def["shift_calendar"]

        shift = calendars.fetch(activity_def.fetch("shift_calendar"))
        duration = act.fetch("duration_hours")
        st, ot = GoldenEstimateMath.split_shift_hours(duration, shift)
        expect(st).to eq(GoldenEstimateMath.d(act.fetch("st_hours"))), "ST mismatch for #{key}"
        expect(ot).to eq(GoldenEstimateMath.d(act.fetch("ot_hours"))), "OT mismatch for #{key}"
        expect((st + ot).round(4)).to eq(GoldenEstimateMath.d(duration))
      end
    end

    it "keeps OT burden rates above ST burden rates for labor bases" do
      ot_mult = GoldenEstimateMath.d(burden.fetch("ot_multiplier"))
      expect(ot_mult).to eq(GoldenEstimateMath.d("1.5000"))

      fixture.fetch("resources").each_value do |res|
        next unless res["class"] == "labor"

        st = GoldenEstimateMath.burdened_labor_rate(res.fetch("base_rate"), burden)
        ot = GoldenEstimateMath.burdened_labor_rate(res.fetch("base_rate"), burden, ot_mult: ot_mult)
        expect(ot).to be > st
      end
    end
  end

  describe "dot_culvert_storm_drain" do
    include_examples "internally consistent golden estimate", "dot_culvert_storm_drain"

    it "includes OT hours on field pipe activities" do
      activities = load_fixture("dot_culvert_storm_drain").dig("expected", "activities")
      expect(GoldenEstimateMath.d(activities.dig("rcp_18", "ot_hours"))).to be > 0
      expect(GoldenEstimateMath.d(activities.dig("rcp_24", "ot_hours"))).to be > 0
    end
  end

  describe "mass_earthwork_haul_spread" do
    include_examples "internally consistent golden estimate", "mass_earthwork_haul_spread"

    it "prices haul with a multi-truck fleet duration" do
      fixture = load_fixture("mass_earthwork_haul_spread")
      haul = fixture.fetch("bid_items").find { |i| i["owner_item_no"] == "203-2" }
        .fetch("activities").first
      expect(GoldenEstimateMath.d(haul.fetch("fleet_qty"))).to eq(GoldenEstimateMath.d("3.0000"))
      expect(GoldenEstimateMath.d(haul.fetch("duration_hours"))).to eq(GoldenEstimateMath.d("187.5000"))
    end
  end

  describe "curb_gutter_paving" do
    include_examples "internally consistent golden estimate", "curb_gutter_paving"

    it "uses OT on curb while paving stays ST-only on 8-hr shifts" do
      activities = load_fixture("curb_gutter_paving").dig("expected", "activities")
      expect(GoldenEstimateMath.d(activities.dig("curb", "ot_hours"))).to be > 0
      expect(GoldenEstimateMath.d(activities.dig("asphalt", "ot_hours"))).to eq(0)
    end
  end

  it "ships exactly three golden estimate YAML fixtures" do
    ymls = Dir[golden_fixture_dir.join("*.yml")].map { |p| File.basename(p) }.sort
    expect(ymls).to eq(%w[
      curb_gutter_paving.yml
      dot_culvert_storm_drain.yml
      mass_earthwork_haul_spread.yml
    ])
  end
end
