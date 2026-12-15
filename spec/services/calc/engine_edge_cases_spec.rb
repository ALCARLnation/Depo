# frozen_string_literal: true

require "rails_helper"

RSpec.describe Calc::Engine do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Edge Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "persists balanced_unit_price and tracks sold variance" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "10", description: "Direct", qty: "100.0000",
        unit: "LF", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Install", qty: "100.0000", unit: "LF",
        calc_mode: "fixed_hours", duration_hours: "10.0", position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "SUB-01", resource_class: "subcontract",
        qty: "1.0", utilization_factor: "1.0", base_rate: "500.0000",
        rate_source_lineage: "bid_override", position: 0
      )

      revision.recalculate!
      expect(item.reload.balanced_unit_price).to be_present
      expect(item.balanced_unit_price).to be > 0

      item.update!(sold_unit_price: item.balanced_unit_price + BigDecimal("1.0000"))
      revision.recalculate!
      expect(revision.bid_summary.unbalanced_adjustments).to eq(BigDecimal("100.00"))
    end
  end

  it "does not divide by zero when direct_total is zero" do
    as_tenant(tenant) do
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "MOB", description: "Mob", qty: "1.0",
        unit: "LS", item_type: "indirect", lump_amount: "1000.00", position: 0
      )
      expect { revision.recalculate! }.not_to raise_error
      expect(revision.bid_summary.indirect_cost).to eq(BigDecimal("1000.00"))
    end
  end

  it "costs subcontract/trucking/other resources into direct_cost" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "20", description: "Haul", qty: "1.0",
        unit: "LS", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Truck", qty: "1.0", unit: "LS",
        calc_mode: "fixed_hours", duration_hours: "5.0", position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "TRK-SUB", resource_class: "trucking",
        qty: "2.0", utilization_factor: "1.0", base_rate: "100.0000",
        rate_source_lineage: "bid_override", position: 0
      )
      revision.recalculate!
      expect(activity.reload.direct_cost).to eq(BigDecimal("200.00"))
    end
  end

  it "uses lump_amount only for indirects without double-counting activities" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "MOB", description: "Mob", qty: "1.0",
        unit: "LS", item_type: "indirect", lump_amount: "5000.00", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Ignored child", qty: "1.0", unit: "LS",
        calc_mode: "fixed_hours", duration_hours: "10.0", position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "LAB", resource_class: "labor",
        qty: "1.0", utilization_factor: "1.0", base_rate: "50.0000",
        rate_source_lineage: "bid_override", position: 0
      )
      revision.recalculate!
      expect(item.reload.direct_cost).to eq(BigDecimal("5000.00"))
      expect(revision.bid_summary.indirect_cost).to eq(BigDecimal("5000.00"))
    end
  end

  it "falls back to an 8-hr ST shift when calendar key is blank" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "30", description: "Manual", qty: "80.0",
        unit: "HR", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "No shift key", qty: "80.0", unit: "HR",
        calc_mode: "fixed_hours", duration_hours: "80.0", shift_calendar_key: nil, position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "LAB", resource_class: "labor",
        qty: "1.0", utilization_factor: "1.0", base_rate: "30.0000",
        rate_source_lineage: "bid_override", position: 0
      )
      expect { revision.recalculate! }.not_to raise_error
      expect(activity.reload.st_hours).to eq(BigDecimal("80.0"))
      expect(activity.ot_hours).to eq(BigDecimal("0.0"))
    end
  end
end
