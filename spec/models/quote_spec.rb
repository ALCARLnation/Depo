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

  it "treats past valid_until received quotes as expired" do
    as_tenant(tenant) do
      quote = revision.quotes.create!(
        vendor_name: "StaleCo", amount: "1000.00", status: "received", valid_until: Date.current - 2
      )
      expect(quote).to be_expired
      quote.update!(status: "awarded")
      expect(quote).not_to be_expired
    end
  end

  it "awards with replace-self-perform; switching to a higher quote requires a reason" do
    as_tenant(tenant) do
      pkg = revision.quote_packages.create!(tenant: tenant, name: "Pipe supply")
      a = pkg.quotes.create!(tenant: tenant, bid_revision: revision, vendor_name: "A", amount: "900.00", status: "received")
      b = pkg.quotes.create!(tenant: tenant, bid_revision: revision, vendor_name: "B", amount: "1100.00", status: "received")

      a.award!(replace_self_perform: true)
      expect(a.reload.status).to eq("awarded")
      expect(a.replaces_self_perform).to eq(true)

      expect { b.award!(replace_self_perform: false) }.to raise_error(Quotes::Award::MissingDecisionReason)

      b.award!(replace_self_perform: false, decision_reason: "A lacked bonding")
      expect(b.reload.status).to eq("awarded")
      expect(a.reload.status).to eq("rejected")
      expect(a.decision_reason).to include("bonding")
      expect(a.replaces_self_perform).to eq(false)
    end
  end


  it "requires decision_reason when awarding above a lower received quote and rejects the lower" do
    as_tenant(tenant) do
      pkg = revision.quote_packages.create!(tenant: tenant, name: "Haul")
      low = pkg.quotes.create!(tenant: tenant, bid_revision: revision, vendor_name: "LowCo", amount: "800.00", status: "received")
      high = pkg.quotes.create!(tenant: tenant, bid_revision: revision, vendor_name: "HighCo", amount: "1000.00", status: "received")

      expect {
        high.award!
      }.to raise_error(Quotes::Award::MissingDecisionReason)

      high.award!(decision_reason: "Excluded low bidder — missing traffic control")
      expect(high.reload.status).to eq("awarded")
      expect(high.decision_reason).to include("traffic control")
      expect(low.reload.status).to eq("rejected")
      expect(low.decision_reason).to include("traffic control")
    end
  end
end
