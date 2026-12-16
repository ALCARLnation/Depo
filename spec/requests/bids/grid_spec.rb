# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bids::Grid", type: :request do
  let(:tenant) { create_tenant! }
  let(:user) { create_user!(tenant: tenant, role: "estimator") }
  let(:admin) { create_user!(tenant: tenant, role: "admin", email: "admin-#{SecureRandom.hex(3)}@example.com") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Grid Bid", kit_revision: kit) } }
  let!(:revision) do
    as_tenant(tenant) do
      rev = bid.bid_revisions.first
      rev.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Item", qty: "10.0000",
        unit: "EA", item_type: "direct", position: 0
      )
      rev
    end
  end
  let(:bid_item_id) { as_tenant(tenant) { revision.bid_items.first.id } }

  before { sign_in_as(user) }

  it "returns grid JSON with string decimals" do
    get bid_bid_revision_grid_path(bid, revision), as: :json
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["rows"].first["qty"]).to eq("10.0000")
    expect(body["columns"]).to be_present
    expect(body["columns"].map { |c| c["id"] }).to include("standby_rate")
    expect(body["hidden_columns"]).to eq([])
  end

  it "omits workspace-hidden columns such as standby_rate" do
    as_tenant(tenant) do
      WorkspaceProfile.create!(
        tenant: tenant,
        scope: "user",
        user_id: user.id,
        settings: { "hidden_columns" => [ "standby_rate" ] }
      )
    end

    get bid_bid_revision_grid_path(bid, revision), as: :json
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    ids = body["columns"].map { |c| c["id"] }
    expect(ids).not_to include("standby_rate")
    expect(ids).to include("label", "operating_rate")
    expect(body["hidden_columns"]).to include("standby_rate")
  end

  it "batch-patches and returns recalculated rollups" do
    patch bid_bid_revision_grid_path(bid, revision),
          params: { patches: [ { kind: "bid_item", id: bid_item_id, field: "qty", value: "15.0000" } ] },
          as: :json
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["rows"].first["qty"]).to eq("15.0000")
    expect(body["summary"]).to be_a(Hash)
  end

  it "inserts an assembly under a bid item" do
    assembly_id = as_tenant(tenant) { kit.assemblies.find_by!(code: "ASM-CURB-6").id }
    post insert_assembly_bid_bid_revision_grid_path(bid, revision),
         params: { bid_item_id: bid_item_id, assembly_id: assembly_id },
         as: :json
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["rows"].any? { |r| r["kind"] == "activity" }).to eq(true)
    expect(body["rows"].any? { |r| r["lineage"] == "pinned_kit" }).to eq(true)
  end
end
