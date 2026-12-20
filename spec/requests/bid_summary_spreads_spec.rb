# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bid summary spread allocations", type: :request do
  it "surfaces spread method, source indirects, and per-item allocations" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil
    dig_spread = nil
    haul_spread = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Spread Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.update!(spread_method: "pro_rata_cost")

      dig = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "10", description: "Excavate", qty: "100.0",
        unit: "CY", item_type: "direct", position: 0
      )
      dig_act = dig.activities.create!(
        tenant: tenant, description: "Dig", qty: "100.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "10.0", position: 0
      )
      dig_act.activity_resources.create!(
        tenant: tenant, resource_code: "LB-01", resource_class: "labor",
        qty: "1.0", utilization_factor: "1.0", base_rate: "50.0000",
        ownership_rate: "0", operating_rate: "0", standby_rate: "0",
        rate_source_lineage: "bid_override", position: 0
      )

      haul = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "20", description: "Haul", qty: "50.0",
        unit: "CY", item_type: "direct", position: 1
      )
      haul_act = haul.activities.create!(
        tenant: tenant, description: "Truck", qty: "50.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "5.0", position: 0
      )
      haul_act.activity_resources.create!(
        tenant: tenant, resource_code: "LB-02", resource_class: "labor",
        qty: "1.0", utilization_factor: "1.0", base_rate: "40.0000",
        ownership_rate: "0", operating_rate: "0", standby_rate: "0",
        rate_source_lineage: "bid_override", position: 0
      )

      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "GC-FUEL", description: "Fuel truck standby",
        qty: "1.0", unit: "LS", item_type: "indirect", lump_amount: "300.00", position: 2
      )

      revision.recalculate!
      dig_spread = Bids::DecimalFormat.call(dig.reload.spread_allocation, 2)
      haul_spread = Bids::DecimalFormat.call(haul.reload.spread_allocation, 2)
      expect(dig.spread_allocation.to_d).to be > 0
      expect(haul.spread_allocation.to_d).to be > 0
      expect(revision.spread_allocations.count).to eq(1)
    end

    sign_in_as(estimator)
    get summary_bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Indirect spread allocations")
    expect(response.body).to include("pro_rata_cost")
    expect(response.body).to include("GC-FUEL")
    expect(response.body).to include("Fuel truck standby")
    expect(response.body).to include("300.00")
    expect(response.body).to include("Excavate")
    expect(response.body).to include("Haul")
    expect(response.body).to include(dig_spread)
    expect(response.body).to include(haul_spread)
    expect(response.body).to include("Rolled base")
  end
end
