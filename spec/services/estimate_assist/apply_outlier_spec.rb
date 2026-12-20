# frozen_string_literal: true

require "rails_helper"

RSpec.describe EstimateAssist::ApplyOutlier do
  it "inserts a mobilization BidItem for missing_mob and marks the suggestion applied" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Outlier Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "10", description: "Earthwork cut", qty: "100",
        unit: "CY", item_type: "direct", position: 0
      )
      revision.recalculate!

      run = EstimateAssistRun.create!(
        tenant: tenant,
        bid_revision: revision,
        requested_by: estimator,
        run_type: "outlier_scan",
        input: {},
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id, tenant_id: run.tenant_id)
      run.reload
      expect(run).to be_completed

      mob_index = run.suggestions.index { |s| s["code"] == "missing_mob" }
      expect(mob_index).to be_present

      before = revision.bid_items.count
      item = described_class.call!(run: run.reload, suggestion_index: mob_index, by: estimator)
      expect(item.description).to eq("Mobilization")
      expect(item.unit).to eq("LS")
      expect(revision.bid_items.reload.count).to eq(before + 1)
      expect(run.reload.suggestions[mob_index]["applied_at"]).to be_present
      expect(run.suggestions[mob_index]["applied_to_bid_item_id"]).to eq(item.id)

      expect {
        described_class.call!(run: run, suggestion_index: mob_index, by: estimator)
      }.to raise_error(ArgumentError, /already applied/)
    end
  end
end
