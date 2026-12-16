# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Assist rate sheet sample CSV", type: :request do
  it "downloads the sample rate sheet and can parse it into a KitChangeProposal" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Rate Sheet Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Work", qty: "1",
        unit: "LS", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Dig", qty: "1", unit: "LS",
        calc_mode: "fixed_hours", duration_hours: "1.0", position: 0
      )
      %w[DZ-01 TRK-01].each_with_index do |code, idx|
        activity.activity_resources.create!(
          tenant: tenant, resource_code: code, resource_class: "equipment",
          qty: "1.0", utilization_factor: "1.0", base_rate: "0",
          ownership_rate: "10.0000", operating_rate: "40.0000", standby_rate: "0",
          rate_source_lineage: "pinned_kit", position: idx
        )
      end
      revision.recalculate!
    end

    sign_in_as(estimator)
    get sample_rate_sheet_bid_bid_revision_estimate_assist_runs_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/csv")
    expect(response.body).to include("code,operating_rate")
    expect(response.body).to include("DZ-01")
    expect(response.body).to include("TRK-01")

    post bid_bid_revision_estimate_assist_runs_path(bid, revision), params: {
      run_type: "quote_parse",
      csv: fixture_file_upload("demo_rate_sheet.csv", "text/csv")
    }
    expect(response).to redirect_to(%r{/estimate_assist_runs/\d+})

    as_tenant(tenant) do
      run = revision.estimate_assist_runs.order(:id).last
      expect(run.run_type).to eq("quote_parse")
      expect(run).to be_completed
      opened = run.suggestions.detect { |s| s["code"] == "kit_change_proposal_opened" }
      expect(opened).to be_present
      proposal = KitChangeProposal.find(opened["kit_change_proposal_id"])
      expect(proposal).to be_open
      expect(proposal.diff_set.map { |op| op["code"] }).to include("DZ-01", "TRK-01")
    end
  end
end
