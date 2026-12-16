# frozen_string_literal: true

require "rails_helper"
require "stringio"

RSpec.describe "Bids CSV import/export" do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "CSV Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "imports owner items and exports hierarchy strings" do
    as_tenant(tenant) do
      csv = <<~CSV
        owner_item_no,description,qty,unit,item_type
        100,Mass excavate,1000.0000,CY,direct
        MOB,Mobilization,1.0000,LS,indirect
      CSV
      Bids::CsvImporter.call!(bid_revision: revision, io: StringIO.new(csv))
      expect(revision.bid_items.count).to eq(2)

      out = Bids::CsvExporter.call(revision)
      expect(out).to include("Mass excavate")
      expect(out).to include("1000.0000")
      expect(out.lines.first).to include("owner_item_no")
      expect(out.lines.first).to include("spread_allocation")
      expect(out).to include("estimate_snapshot")
    end
  end
end

