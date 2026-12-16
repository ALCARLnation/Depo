# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bid revision JSON export", type: :request do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:estimator) { create_user!(tenant: tenant, role: "estimator") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "JSON Export Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  before { sign_in_as(estimator) }

  it "downloads an estimate_snapshot JSON while draft" do
    as_tenant(tenant) { revision.recalculate! }

    get export_json_bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/json")
    body = JSON.parse(response.body)
    expect(body["winning_budget"]).to eq(false)
    expect(body["export_kind"]).to eq("estimate_snapshot")
    expect(body["summary"]["total_bid_price"]).to be_present
  end

  it "downloads winning_budget JSON after freeze and shows the link" do
    as_tenant(tenant) do
      revision.recalculate!
      revision.freeze!(by: admin)
    end

    get bid_bid_revision_path(bid, revision)
    expect(response.body).to include("Export winning budget JSON")

    get export_json_bid_bid_revision_path(bid, revision)
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["winning_budget"]).to eq(true)
    expect(body["export_kind"]).to eq("winning_budget")
    expect(AuditEvent.where(action: "bid_revision.json_exported").count).to eq(1)
  end
end
