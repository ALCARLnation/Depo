# frozen_string_literal: true

require "rails_helper"

RSpec.describe Quote do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Q Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "requires decision_reason when rejected" do
    as_tenant(tenant) do
      quote = revision.quotes.new(vendor_name: "LowCo", amount: "1000.00", status: "rejected")
      expect(quote).not_to be_valid
      expect(quote.errors[:decision_reason]).to be_present

      quote.decision_reason = "Missing traffic control"
      expect(quote).to be_valid
    end
  end

  it "awards with replace-self-perform and unawards siblings in the package" do
    as_tenant(tenant) do
      pkg = revision.quote_packages.create!(tenant: tenant, name: "Pipe supply")
      a = pkg.quotes.create!(tenant: tenant, bid_revision: revision, vendor_name: "A", amount: "900.00", status: "received")
      b = pkg.quotes.create!(tenant: tenant, bid_revision: revision, vendor_name: "B", amount: "1100.00", status: "received")

      a.award!(replace_self_perform: true)
      expect(a.reload.status).to eq("awarded")
      expect(a.replaces_self_perform).to eq(true)

      b.award!(replace_self_perform: false)
      expect(b.reload.status).to eq("awarded")
      expect(a.reload.status).to eq("received")
      expect(a.replaces_self_perform).to eq(false)
    end
  end
end
