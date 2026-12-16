# frozen_string_literal: true

require "rails_helper"

RSpec.describe EstimateAssist::OutlierAuditor do
  it "flags zero-dollar direct items and missing mob" do
    tenant = create_tenant!
    create_user!(tenant: tenant, role: "estimator")
    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "Demo Job", status: "open")
      revision = bid.bid_revisions.create!(
        tenant: tenant,
        revision_number: 1,
        status: "draft",
        markup_pct: "0.12",
        spread_method: "pro_rata_cost",
        burden_snapshot: {},
        bond_tiers: [],
        shift_calendars: {}
      )
      item = revision.bid_items.create!(
        tenant: tenant,
        owner_item_no: "10",
        description: "Earthwork",
        qty: "100",
        unit: "CY",
        item_type: "direct",
        direct_cost: "0",
        position: 0
      )
      item.activities.create!(
        tenant: tenant,
        description: "Excavate",
        qty: "100",
        unit: "CY",
        calc_mode: "production",
        production_rate: "50",
        position: 0
      )

      suggestions = described_class.call(revision)
      codes = suggestions.map { |s| s["code"] }
      expect(codes).to include("zero_dollar_item", "missing_mob", "missing_demob")
    end
  end

  it "flags expired received quotes" do
    tenant = create_tenant!
    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "Quote Job", status: "open")
      revision = bid.bid_revisions.create!(
        tenant: tenant,
        revision_number: 1,
        status: "draft",
        markup_pct: "0.12",
        spread_method: "pro_rata_cost",
        burden_snapshot: {},
        bond_tiers: [],
        shift_calendars: {}
      )
      package = revision.quote_packages.create!(tenant: tenant, name: "Haul", scope_description: "Trucking")
      quote = package.quotes.create!(
        tenant: tenant,
        bid_revision: revision,
        vendor_name: "Expired Haul Co",
        amount: "5000.00",
        status: "received",
        valid_until: Date.current - 1
      )

      suggestions = described_class.call(revision)
      expired = suggestions.find { |s| s["code"] == "expired_quote" }
      expect(expired).to be_present
      expect(expired["quote_id"]).to eq(quote.id)
      expect(expired["message"]).to match(/Expired Haul Co/)
    end
  end

  it "flags extreme sold-vs-balanced unit price unbalance" do
    tenant = create_tenant!
    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "Unbalance Job", status: "open")
      revision = bid.bid_revisions.create!(
        tenant: tenant,
        revision_number: 1,
        status: "draft",
        markup_pct: "0.12",
        spread_method: "pro_rata_cost",
        burden_snapshot: {},
        bond_tiers: [],
        shift_calendars: {}
      )
      item = revision.bid_items.create!(
        tenant: tenant,
        owner_item_no: "20",
        description: "Haul",
        qty: "100",
        unit: "CY",
        item_type: "direct",
        position: 0
      )
      activity = item.activities.create!(
        tenant: tenant,
        description: "Haul dirt",
        qty: "100",
        unit: "CY",
        calc_mode: "fixed_hours",
        duration_hours: "10",
        position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant,
        resource_code: "SUB-01",
        resource_class: "subcontract",
        qty: "1",
        utilization_factor: "1",
        base_rate: "500.0000",
        rate_source_lineage: "bid_override",
        position: 0
      )
      revision.recalculate!
      item.reload
      expect(item.balanced_unit_price).to be_present
      item.update!(sold_unit_price: (item.balanced_unit_price.to_d * BigDecimal("1.20")).round(4))
      revision.recalculate!

      suggestions = described_class.call(revision.reload)
      flag = suggestions.find { |s| s["code"] == "extreme_unbalanced" }
      expect(flag).to be_present
      expect(flag["bid_item_id"]).to eq(item.id)
      expect(flag["message"]).to match(/20%|threshold 10/)
      expect(described_class.extreme_unbalance?(item.reload)).to eq(true)
    end
  end
end
