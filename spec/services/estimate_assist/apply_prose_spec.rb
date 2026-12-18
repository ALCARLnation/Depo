# frozen_string_literal: true

require "rails_helper"

RSpec.describe EstimateAssist::ApplyProse do
  it "writes proposal prose onto BidSummary and marks the suggestion applied" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Prose Bid", project_code: "prose-1", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "10", description: "Mass excavate", qty: "1000",
        unit: "CY", item_type: "direct", position: 0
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
      expect(run).to be_completed
      expect(run.suggestions.first["code"]).to eq("prose_draft")
      expect(run.suggestions.first["inclusions"]).to be_present

      summary = described_class.call!(run: run.reload, suggestion_index: 0, by: estimator)
      expect(summary.proposal_inclusions).to include("Mass excavate")
      expect(summary.proposal_exclusions).to include("Hazardous materials")
      expect(summary.proposal_clarifications).to be_present
      expect(run.reload.suggestions.first["applied_at"]).to be_present

      expect {
        described_class.call!(run: run, suggestion_index: 0, by: estimator)
      }.to raise_error(ArgumentError, /already applied/)
    end
  end

  it "survives recalculate without wiping prose fields" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Prose Persist", kit_revision: kit)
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
        run_type: "proposal_prose",
        input: {},
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id, tenant_id: run.tenant_id)
      described_class.call!(run: run.reload, suggestion_index: 0, by: estimator)

      inclusions = revision.bid_summary.reload.proposal_inclusions
      revision.recalculate!
      expect(revision.bid_summary.reload.proposal_inclusions).to eq(inclusions)
    end
  end
end
