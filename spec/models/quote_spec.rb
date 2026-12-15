# frozen_string_literal: true

require "rails_helper"

RSpec.describe Quote, type: :model do
  it "requires decision_reason when rejected" do
    tenant = create_tenant!
    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "Q", status: "open")
      revision = bid.bid_revisions.create!(
        tenant: tenant,
        revision_number: 1,
        markup_pct: "0.1",
        burden_snapshot: {},
        bond_tiers: [],
        shift_calendars: {}
      )
      quote = revision.quotes.new(
        tenant: tenant,
        vendor_name: "Low Bidder LLC",
        amount: "1000.00",
        status: "rejected",
        decision_reason: nil
      )
      expect(quote).not_to be_valid
      expect(quote.errors[:decision_reason]).to be_present

      quote.decision_reason = "Excluded low bidder — missing traffic control & bonding"
      expect(quote).to be_valid
    end
  end
end
