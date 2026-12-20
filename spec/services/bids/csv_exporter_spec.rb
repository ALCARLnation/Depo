# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bids::CsvExporter do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Budget CSV", kit_revision: kit) } }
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
        tenant: tenant, owner_item_no: "GC", description: "Standby", qty: "1.0",
        unit: "LS", item_type: "indirect", lump_amount: "100.00", position: 1
      )
      revision.recalculate!
      item.reload.update!(sold_unit_price: item.balanced_unit_price + BigDecimal("1.0000"))
      revision.recalculate!
    end
  end

  it "exports estimate_snapshot meta, summary, sold, and spread columns while draft" do
    as_tenant(tenant) do
      out = described_class.call(revision.reload)
      header = out.lines.first
      expect(header).to include("spread_allocation")
      expect(header).to include("sold_unit_price")
      expect(header).to include("balanced_unit_price")
      expect(out).to include("estimate_snapshot")
      expect(out).to include("export_kind")
      expect(out).to include("spread_method")
      expect(out).to include("pro_rata_cost")
      expect(out).to include("total_bid_price")
      expect(out).to include("Excavate")
      table = CSV.parse(out, headers: true)
      item_row = table.find { |r| r["level"] == "bid_item" && r["owner_item_no"] == "10" }
      expect(item_row["spread_allocation"]).to match(/\A-?\d+\.\d{2}\z/)
      expect(item_row["spread_allocation"].to_d).to be > 0
      expect(item_row["sold_unit_price"]).to be_present
      expect(item_row["balanced_unit_price"]).to be_present
      expect(table.find { |r| r["level"] == "meta" && r["description"] == "winning_budget" }["calc_mode"]).to eq("false")
    end
  end

  it "marks winning_budget after freeze" do
    as_tenant(tenant) do
      revision.freeze!(by: admin)
      out = described_class.call(revision.reload)
      expect(out).to include("winning_budget")
      table = CSV.parse(out, headers: true)
      expect(table.find { |r| r["level"] == "meta" && r["description"] == "export_kind" }["calc_mode"]).to eq("winning_budget")
      expect(table.find { |r| r["level"] == "meta" && r["description"] == "winning_budget" }["calc_mode"]).to eq("true")
    end
  end
end
