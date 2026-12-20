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

  it "batch-patches sold_unit_price and exposes balanced / unbalance in grid JSON" do
    as_tenant(tenant) do
      item = revision.bid_items.first
      activity = item.activities.create!(
        tenant: tenant, description: "Work", qty: "10.0000", unit: "EA",
        calc_mode: "fixed_hours", duration_hours: "2.0", position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "LB-01", resource_class: "labor",
        qty: "1.0", utilization_factor: "1.0", base_rate: "40.0000",
        ownership_rate: "0", operating_rate: "0", standby_rate: "0",
        rate_source_lineage: "bid_override", position: 0
      )
      revision.recalculate!
    end

    item = as_tenant(tenant) { revision.bid_items.first.reload }
    balanced = item.balanced_unit_price
    expect(balanced).to be_present
    sold = (balanced + BigDecimal("0.5000")).round(4)

    patch bid_bid_revision_grid_path(bid, revision),
          params: {
            patches: [ {
              kind: "bid_item",
              id: item.id,
              field: "sold_unit_price",
              value: Bids::DecimalFormat.call(sold)
            } ]
          },
          as: :json
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    row = body["rows"].find { |r| r["id"] == "bid_item:#{item.id}" }
    expect(row["sold_unit_price"]).to eq(Bids::DecimalFormat.call(sold))
    expect(row["balanced_unit_price"]).to be_present
    expect(body["columns"].map { |c| c["id"] }).to include("sold_unit_price", "balanced_unit_price")
    expect(BigDecimal(body["summary"]["unbalanced_adjustments"])).to be > 0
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

  it "duplicates an activity via the grid hotkey endpoint" do
    activity_id = as_tenant(tenant) do
      item = revision.bid_items.first
      activity = item.activities.create!(
        tenant: tenant, description: "Work", qty: "10.0000", unit: "EA",
        calc_mode: "fixed_hours", duration_hours: "2.0", position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "SUB-01", resource_class: "subcontract",
        qty: "1.0", utilization_factor: "1.0", base_rate: "40.0000",
        rate_source_lineage: "bid_override", position: 0
      )
      revision.recalculate!
      activity.id
    end

    post duplicate_activity_bid_bid_revision_grid_path(bid, revision),
         params: { activity_id: activity_id },
         as: :json
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["rows"].count { |r| r["kind"] == "activity" }).to be >= 2
    expect(body["rows"].any? { |r| r["kind"] == "activity" && r["label"].to_s.include?("(copy)") }).to eq(true)
  end

  it "exposes workspace hotkeys in grid JSON" do
    as_tenant(tenant) do
      WorkspaceProfile.create!(
        tenant: tenant,
        scope: "user",
        user_id: user.id,
        settings: { "hotkeys" => { "ctrl+d" => "duplicate" } }
      )
    end

    get bid_bid_revision_grid_path(bid, revision), as: :json
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["hotkeys"]["ctrl+d"]).to eq("duplicate")
  end
end
