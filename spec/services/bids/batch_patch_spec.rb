# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bids::BatchPatch do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin", name: "Admin") }
  let(:kit) do
    as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) }
  end
  let(:bid) do
    as_tenant(tenant) do
      Bids::Creator.call!(tenant: tenant, name: "Test Bid", kit_revision: kit)
    end
  end
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  before do
    as_tenant(tenant) do
      revision.bid_items.create!(
        tenant: tenant,
        owner_item_no: "10",
        description: "Pipe",
        qty: "100.0000",
        unit: "LF",
        item_type: "direct",
        position: 0
      )
    end
  end

  it "patches qty as BigDecimal and recalculates summary" do
    as_tenant(tenant) do
      item = revision.bid_items.first
      payload = described_class.call!(
        bid_revision: revision,
        patches: [ { "kind" => "bid_item", "id" => item.id, "field" => "qty", "value" => "120.5000" } ]
      )
      expect(item.reload.qty).to eq(BigDecimal("120.5000"))
      expect(payload[:rows].first[:qty]).to eq("120.5000")
      expect(payload[:summary]).to be_present
    end
  end

  it "rejects patches on frozen revisions" do
    as_tenant(tenant) do
      revision.update!(frozen_at: Time.current, status: "submitted")
      expect {
        described_class.call!(
          bid_revision: revision,
          patches: [ { "kind" => "bid_item", "id" => revision.bid_items.first.id, "field" => "qty", "value" => "1" } ]
        )
      }.to raise_error(Bids::FrozenError)
    end
  end
end
