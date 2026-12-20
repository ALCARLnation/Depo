# frozen_string_literal: true

require "rails_helper"

RSpec.describe "EstimateAssist apply outlier", type: :request do
  it "inserts a demob item from the Assist UI" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    run = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Outlier UI Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Work", qty: "1",
        unit: "LS", item_type: "direct", position: 0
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
    end

    sign_in_as(estimator)
    demob_index = run.reload.suggestions.index { |s| s["code"] == "missing_demob" }
    expect(demob_index).to be_present

    post apply_suggestion_estimate_assist_run_path(run), params: { suggestion_index: demob_index }
    expect(response).to redirect_to(estimate_assist_run_path(run))
    follow_redirect!
    expect(response.body).to match(/demobilization|Inserted/i)
    expect(run.reload.suggestions[demob_index]["applied_at"]).to be_present
  end
end
