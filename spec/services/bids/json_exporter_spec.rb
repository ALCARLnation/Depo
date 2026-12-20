# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bids::JsonExporter do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "JSON Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  before do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "10", description: "Excavate", qty: "100.0000",
        unit: "CY", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Dig", qty: "100.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "10.0", position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "LB-01", resource_class: "labor",
        qty: "1.0", utilization_factor: "1.0", base_rate: "50.0000",
        ownership_rate: "0", operating_rate: "0", standby_rate: "0",
        rate_source_lineage: "bid_override", position: 0
      )
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "GC-FUEL", description: "Fuel standby",
        qty: "1.0", unit: "LS", item_type: "indirect", lump_amount: "100.00", position: 1
      )
      revision.recalculate!
    end
  end

  it "exports estimate_snapshot JSON with string decimals while draft" do
    as_tenant(tenant) do
      # Freeze time so call vs to_json cannot diverge on exported_at second boundary.
      travel_to Time.utc(2026, 12, 16, 12, 0, 0) do
        payload = described_class.call(revision)
        expect(payload["format"]).to eq(described_class::FORMAT)
        expect(payload["export_kind"]).to eq("estimate_snapshot")
        expect(payload["winning_budget"]).to eq(false)
        expect(payload["exported_at"]).to eq("2026-12-16T12:00:00Z")
        expect(payload["summary"]["total_bid_price"]).to match(/\A-?\d+\.\d{2}\z/)
        expect(payload["revision"]["spread_method"]).to eq("pro_rata_cost")
        expect(payload["spread_allocations"]).to be_an(Array)
        expect(payload["spread_allocations"].first["source_owner_item_no"]).to eq("GC-FUEL")
        expect(payload["spread_allocations"].first["amount"]).to eq("100.00")
        expect(payload["items"]).to be_an(Array)
        direct = payload["items"].find { |i| i["item_type"] == "direct" }
        expect(direct["qty"]).to match(/\A-?\d+\.\d{4}\z/)
        expect(direct["spread_allocation"]).to match(/\A-?\d+\.\d{2}\z/)
        expect(direct["spread_allocation"].to_d).to be > 0
        expect(direct["activities"].first["spread_allocation"]).to match(/\A-?\d+\.\d{2}\z/)
        expect(JSON.parse(described_class.to_json(revision))).to eq(payload)
      end
    end
  end

  it "marks winning_budget after freeze" do
    as_tenant(tenant) do
      revision.freeze!(by: admin)
      payload = described_class.call(revision.reload)
      expect(payload["export_kind"]).to eq("winning_budget")
      expect(payload["winning_budget"]).to eq(true)
      expect(payload["revision"]["frozen"]).to eq(true)
      expect(payload["revision"]["frozen_at"]).to be_present
    end
  end
end
