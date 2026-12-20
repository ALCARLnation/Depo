# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Quote award decision reason", type: :request do
  it "awards a higher quote with reason and rejects the lower received quote" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    package = nil
    low = nil
    high = nil
    bid = nil
    revision = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Award Reason Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      package = revision.quote_packages.create!(tenant: tenant, name: "Subquotes", scope_description: "Haul")
      low = package.quotes.create!(
        tenant: tenant, bid_revision: revision, vendor_name: "CheapCo", amount: "5000.00", status: "received"
      )
      high = package.quotes.create!(
        tenant: tenant, bid_revision: revision, vendor_name: "SolidCo", amount: "7200.00", status: "received"
      )
    end

    sign_in_as(estimator)

    post award_bid_bid_revision_quote_package_quote_path(bid, revision, package, high),
         params: { replace_self_perform: false }
    expect(response).to redirect_to(bid_bid_revision_quote_package_path(bid, revision, package))
    follow_redirect!
    expect(response.body).to match(/decision_reason required/i)
    expect(high.reload.status).to eq("received")

    post award_bid_bid_revision_quote_package_quote_path(bid, revision, package, high),
         params: { replace_self_perform: false, decision_reason: "Missing bonding on low bidder" }
    expect(response).to redirect_to(bid_bid_revision_quote_package_path(bid, revision, package))
    expect(high.reload.status).to eq("awarded")
    expect(low.reload.status).to eq("rejected")
    expect(low.decision_reason).to include("bonding")
  end
end
