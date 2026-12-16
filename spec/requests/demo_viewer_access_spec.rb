# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Executive viewer access", type: :request do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:viewer) { create_user!(tenant: tenant, role: "viewer", name: "Executive") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Viewer Bid", kit_revision: kit) } }
  let(:revision) do
    as_tenant(tenant) do
      rev = bid.bid_revisions.first
      rev.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Work", qty: "1",
        unit: "LS", item_type: "direct", position: 0
      )
      rev.recalculate!
      rev
    end
  end

  before do
    revision
    sign_in_as(viewer)
  end

  it "reads bids index margins and revision show/summary" do
    get bids_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Viewer Bid")
    as_tenant(tenant) do
      summary = revision.bid_summary
      expect(response.body).to include(Bids::DecimalFormat.call(summary.total_bid_price, 2))
    end

    get bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)

    get summary_bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Bid summary")
  end

  it "forbids grid writes, import, freeze, and Audit" do
    item_id = as_tenant(tenant) { revision.bid_items.first.id }

    patch bid_bid_revision_grid_path(bid, revision),
          params: { patches: [ { kind: "bid_item", id: item_id, field: "qty", value: "2.0000" } ] },
          as: :json
    expect(response).to have_http_status(:forbidden)

    post import_bid_bid_revision_path(bid, revision), params: {
      csv: fixture_file_upload("demo_owner_bid_items.csv", "text/csv")
    }
    expect(response).to redirect_to(root_path)

    post freeze_bid_bid_revision_path(bid, revision)
    expect(response).to redirect_to(root_path)

    get audit_events_path
    expect(response).to redirect_to(root_path)
  end
end
