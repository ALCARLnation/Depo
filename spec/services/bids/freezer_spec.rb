# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bids::Freezer do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Freeze Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "freezes a draft revision and blocks recalc" do
    as_tenant(tenant) do
      described_class.call!(bid_revision: revision, by: admin)
      expect(revision.reload).to be_frozen
      expect(revision.status).to eq("submitted")
      expect { revision.recalculate! }.to raise_error(Bids::FrozenError)
      expect(AuditEvent.where(action: "bid_revision.frozen").count).to eq(1)
    end
  end
end
