# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Freeze then generate proposal", type: :request do
  it "freezes the revision and redirects to Generate Proposal when then=proposal" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Freeze Prop Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Work", qty: "1",
        unit: "LS", item_type: "direct", position: 0
      )
      revision.recalculate!
      revision.bid_summary.update!(proposal_inclusions: "Scope as specified")
    end

    sign_in_as(estimator)
    get new_bid_bid_revision_proposal_artifact_path(bid, revision)
    expect(response.body).to match(/Freeze &amp; continue/)

    post freeze_bid_bid_revision_path(bid, revision), params: { then: "proposal" }
    expect(response).to redirect_to(new_bid_bid_revision_proposal_artifact_path(bid, revision))
    expect(revision.reload).to be_frozen

    follow_redirect!
    expect(response.body).to include("Scope as specified")
    expect(response.body).not_to match(/Freeze &amp; continue/)
  end
end
