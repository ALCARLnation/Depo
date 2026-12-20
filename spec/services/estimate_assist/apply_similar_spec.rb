# frozen_string_literal: true

require "rails_helper"

RSpec.describe EstimateAssist::ApplySimilar do
  it "copies similar structure onto a new bid item and marks the suggestion applied" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)

      past = Bids::Creator.call!(tenant: tenant, name: "Past Mass Job", project_code: "past-1", kit_revision: kit)
      past_rev = past.bid_revisions.first
      past_item = past_rev.bid_items.create!(
        tenant: tenant, owner_item_no: "10", description: "Mass excavate", qty: "5000",
        unit: "CY", item_type: "direct", position: 0
      )
      Bids::AssemblyInserter.call!(
        bid_revision: past_rev,
        bid_item: past_item,
        assembly: kit.assemblies.find_by!(code: "ASM-MASS-EX")
      )

      current = Bids::Creator.call!(tenant: tenant, name: "New Mass Job", project_code: "new-1", kit_revision: kit)
      revision = current.bid_revisions.first

      run = EstimateAssistRun.create!(
        tenant: tenant,
        bid_revision: revision,
        requested_by: estimator,
        run_type: "draft_from_similar",
        input: { "query" => "Mass" },
        status: "pending"
      )
      EstimateAssistRunJob.perform_now(run.id, tenant_id: run.tenant_id)
      run.reload
      expect(run).to be_completed
      expect(run.suggestions.first["code"]).to eq("suggested_structure")

      before_count = BidItem.unscoped_for_tenant(tenant).where(bid_revision_id: revision.id).count
      item = described_class.call!(run: run.reload, suggestion_index: 0, by: estimator)
      expect(item).to be_persisted
      expect(BidItem.unscoped_for_tenant(tenant).where(bid_revision_id: revision.id).count).to eq(before_count + 1)
      activity_count = Activity.unscoped_for_tenant(tenant).where(bid_item_id: item.id).count
      expect(activity_count).to be > 0
      expect(ActivityResource.unscoped_for_tenant(tenant).joins(:activity).where(activities: { bid_item_id: item.id }).count).to be > 0
      expect(run.reload.suggestions.first["applied_at"]).to be_present
      expect(run.suggestions.first["applied_to_bid_item_id"]).to eq(item.id)

      expect {
        described_class.call!(run: run, suggestion_index: 0, by: estimator)
      }.to raise_error(ArgumentError, /already applied/)
    end
  end
end
