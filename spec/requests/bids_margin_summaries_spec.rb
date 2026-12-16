# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bids index margin summaries", type: :request do
  it "shows latest revision total and margin on the bid list" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    bid = nil

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Margin List Bid", kit_revision: kit)
      revision = bid.bid_revisions.first
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Work", qty: "10",
        unit: "CY", item_type: "direct", position: 0
      )
      revision.bid_items.first.activities.create!(
        tenant: tenant, description: "Dig", qty: "10", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "8.0", position: 0
      ).activity_resources.create!(
        tenant: tenant, resource_code: "LAB-01", resource_class: "labor",
        qty: "1.0", utilization_factor: "1.0", base_rate: "42.7500",
        rate_source_lineage: "pinned_kit", position: 0
      )
      revision.recalculate!
      expect(revision.bid_summary.total_bid_price).to be > 0
      expect(revision.bid_summary.margin_pct).to be_present
    end

    sign_in_as(estimator)
    get bids_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Margin List Bid")
    expect(response.body).to include("Total")
    expect(response.body).to include("Margin")
    as_tenant(tenant) do
      summary = bid.bid_revisions.first.bid_summary
      expect(response.body).to include(Bids::DecimalFormat.call(summary.total_bid_price, 2))
      expect(response.body).to include(Bids::DecimalFormat.call(summary.margin_pct * 100, 2))
    end
  end
end
