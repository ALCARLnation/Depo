# frozen_string_literal: true

require "rails_helper"

RSpec.describe "EstimateAssist apply proposal prose", type: :request do
  it "applies prose to the summary and prefills Generate Proposal" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    run = nil
    bid = nil
    revision = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Prose UI Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "5", description: "Curb & gutter", qty: "200",
        unit: "LF", item_type: "direct", position: 0
      )
      revision.recalculate!

      run = EstimateAssistRun.create!(
        tenant: tenant,
        bid_revision: revision,
        requested_by: estimator,
        run_type: "proposal_prose",
        input: {},
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id, tenant_id: run.tenant_id)
      run.reload
    end

    sign_in_as(estimator)
    expect(run.reload.suggestions.first["code"]).to eq("prose_draft")

    post apply_suggestion_estimate_assist_run_path(run), params: { suggestion_index: 0 }
    expect(response).to redirect_to(estimate_assist_run_path(run))
    follow_redirect!
    expect(response.body).to match(/applied/i)
    expect(run.reload.suggestions.first["applied_at"]).to be_present

    summary = as_tenant(tenant) { revision.bid_summary.reload }
    expect(summary.proposal_inclusions).to include("Curb")

    get new_bid_bid_revision_proposal_artifact_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Curb")
    expect(response.body).to include("Prefills from Assist")
  end
end
