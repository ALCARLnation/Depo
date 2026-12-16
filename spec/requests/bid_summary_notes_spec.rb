# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bid summary strategy notes", type: :request do
  it "saves strategy notes and unbalance rationale, surviving recalculate" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Notes Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Work", qty: "1",
        unit: "LS", item_type: "direct", position: 0
      )
      revision.recalculate!
    end

    sign_in_as(estimator)
    patch update_summary_bid_bid_revision_path(bid, revision), params: {
      strategy_notes: "Win with curb alternate",
      unbalance_rationale: "Front-load mobilization"
    }
    expect(response).to redirect_to(summary_bid_bid_revision_path(bid, revision))

    as_tenant(tenant) do
      summary = revision.bid_summary.reload
      expect(summary.strategy_notes).to include("curb")
      expect(summary.unbalance_rationale).to include("Front-load")
      revision.recalculate!
      expect(revision.bid_summary.reload.strategy_notes).to include("curb")
    end

    get summary_bid_bid_revision_path(bid, revision)
    expect(response.body).to include("Win with curb alternate")
  end

  it "blocks note edits when the revision is frozen" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Frozen Notes", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Work", qty: "1",
        unit: "LS", item_type: "direct", position: 0
      )
      revision.recalculate!
      Bids::Freezer.call!(bid_revision: revision, by: admin)
    end

    sign_in_as(estimator)
    patch update_summary_bid_bid_revision_path(bid, revision), params: {
      strategy_notes: "Should not save"
    }
    expect(response).to redirect_to(summary_bid_bid_revision_path(bid, revision))
    follow_redirect!
    expect(response.body).to match(/frozen/i)
    as_tenant(tenant) do
      expect(revision.bid_summary.reload.strategy_notes.to_s).not_to include("Should not save")
    end
  end
end
