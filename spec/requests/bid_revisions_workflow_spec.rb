# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bid revision workflow", type: :request do
  let(:tenant) { create_tenant! }
  let(:user) { create_user!(tenant: tenant, role: "estimator") }
  let(:admin) { create_user!(tenant: tenant, role: "admin", email: "adm-#{SecureRandom.hex(3)}@example.com") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Workflow Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  before { sign_in_as(user) }

  it "renders grid page and summary" do
    get bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("data-controller=\"bid-grid\"")
    expect(response.body).to include("Duplicate activity")
    expect(response.body).to include("bid-grid#duplicateActivity")

    get summary_bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Bid summary")
  end

  it "freezes the revision" do
    post freeze_bid_bid_revision_path(bid, revision)
    expect(response).to redirect_to(bid_bid_revision_path(bid, revision))
    expect(revision.reload).to be_frozen
  end

  it "exports CSV" do
    as_tenant(tenant) do
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "9", description: "Export me", qty: "1.0000",
        unit: "LS", item_type: "direct", position: 0
      )
    end
    get export_bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")
    expect(response.body).to include("Export me")
  end
end
