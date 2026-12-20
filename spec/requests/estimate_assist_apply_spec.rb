# frozen_string_literal: true

require "rails_helper"

RSpec.describe "EstimateAssist apply suggestion", type: :request do
  it "applies a draft_from_similar suggestion via the UI action" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    run = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      past = Bids::Creator.call!(tenant: tenant, name: "Past Earthwork", kit_revision: kit)
      past_rev = past.bid_revisions.first
      past_item = past_rev.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Earthwork cut", qty: "100",
        unit: "CY", item_type: "direct", position: 0
      )
      Bids::AssemblyInserter.call!(
        bid_revision: past_rev,
        bid_item: past_item,
        assembly: kit.assemblies.find_by!(code: "ASM-MASS-EX")
      )

      bid = Bids::Creator.call!(tenant: tenant, name: "Current Earthwork", kit_revision: kit)
      revision = bid.bid_revisions.first
      run = EstimateAssistRun.create!(
        tenant: tenant,
        bid_revision: revision,
        requested_by: estimator,
        run_type: "draft_from_similar",
        input: { "query" => "Earthwork" },
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id, tenant_id: run.tenant_id)
      run.reload
    end

    sign_in_as(estimator)
    expect(run.reload.suggestions.first["code"]).to eq("suggested_structure")

    post apply_suggestion_estimate_assist_run_path(run), params: { suggestion_index: 0 }
    expect(response).to redirect_to(estimate_assist_run_path(run))
    follow_redirect!
    expect(response.body).to match(/applied/i)
    expect(run.reload.suggestions.first["applied_at"]).to be_present
  end
end
