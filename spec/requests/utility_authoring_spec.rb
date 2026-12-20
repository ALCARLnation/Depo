# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Blank utility estimate", type: :request do
  let(:tenant) { create_tenant! }
  let(:writer) { create_user!(tenant: tenant) }
  let(:kit) { as_tenant(tenant) { KitRevision.create!(version: 1, status: "published") } }

  before do
    sign_in_as(writer)
    post bids_path, params: { bid: { name: "Oak Street Utilities", project_code: "U-42", kit_revision_id: kit.id } }
    as_tenant(tenant) do
      @bid = Bid.find_by!(project_code: "U-42")
      @rev = @bid.bid_revisions.first
    end
    @url = author_bid_bid_revision_grid_path(@bid, @rev)
    get bid_bid_revision_grid_path(@bid, @rev), as: :json
    @grid = response.parsed_body
    expect(@grid["rows"]).to be_empty
  end

  def edit(operation, **attributes)
    post @url, params: { edit: attributes.merge(operation: operation) },
         headers: { "X-Grid-Version" => @grid["grid_version"] }, as: :json
    expect(response.status).to eq(200), response.body.first(300)
    @grid = response.parsed_body
    @grid["rows"].find { |row| row["id"] == @grid["focus_id"] }
  end

  def item(number, description, type = "direct")
    edit("item", owner_item_no: number, description: description, qty: "100", unit: "LF", item_type: type)
  end

  def develop(row)
    activity = edit("activity", parent_id: row["record_id"], description: "Lay pipe", qty: "100",
      unit: "LF", calc_mode: "production", production_rate: "20")
    expect(activity["duration_hours"]).to eq("5.0000")
    { "labor" => "40", "equipment" => "80", "material" => "10", "trucking" => "100" }.each do |kind, rate|
      edit("resource", parent_id: activity["record_id"], resource_code: kind, resource_class: kind, rate: rate, qty: "1")
    end
    activity
  end

  def award_quote
    post bid_bid_revision_quote_packages_path(@bid, @rev), params: { quote_package: { name: "Storm testing" } }
    package = as_tenant(tenant) { @rev.quote_packages.first }
    [ "350", "300" ].each do |amount|
      post bid_bid_revision_quote_package_quotes_path(@bid, @rev, package),
           params: { quote: { vendor_name: "Lab #{amount}", amount: amount, status: "received" } }
    end
    get bid_bid_revision_quote_package_path(@bid, @rev, package)
    expect(response.body.index("Lab 300")).to be < response.body.index("Lab 350")
    low = as_tenant(tenant) { package.quotes.order(:amount).first }
    post award_bid_bid_revision_quote_package_quote_path(@bid, @rev, package, low)
    expect(low.reload.status).to eq("awarded")
    low.id
  end

  it "authors, prices, reviews, freezes, exports and generates the proposal without imported estimate data" do
    develop(item("W1", "Water main"))
    develop(item("S1", "Sanitary sewer"))
    storm = develop(item("D1", "Storm sewer"))
    edit("resource", parent_id: storm["record_id"], quote_id: award_quote)
    edit("item", owner_item_no: "MOB", description: "Mobilization", item_type: "indirect",
      qty: "1", unit: "LS", lump_amount: "600")
    develop(item("ALT", "Optional extension", "alternate"))
    edit("pricing", markup_pct: "0.10", profit_pct: "0.05", tax_pct: "0.05", bond_mode: "flat",
      bond_rate: "0.01", spread_method: "pro_rata_labor")

    # Each base scope costs 5 × (40 + 80) + 100 × 10 + 100 = 1,700.
    # Plus 300 testing and 600 mobilization. 6,000 × 1.15 × 1.05 / 0.99.
    expect(@grid["summary"]).to include("direct_cost" => "5400.00", "indirect_cost" => "600.00",
      "markup_total" => "600.00", "profit_total" => "300.00", "tax_cost" => "345.00",
      "bond_cost" => "73.18", "total_bid_price" => "7318.18")
    direct = @grid["rows"].select { |r| r["kind"] == "bid_item" && r["calc_mode"] == "direct" }
    expect(direct.pluck("spread_allocation")).to eq([ "200.00" ] * 3)
    expect(direct.pluck("balanced_unit_price")).to eq(%w[23.1742 23.1742 26.8333])

    post bid_bid_revision_estimate_assist_runs_path(@bid, @rev), params: { run_type: "outlier_scan" }
    follow_redirect!
    expect(as_tenant(tenant) { @rev.estimate_assist_runs.last }).to be_completed
    post freeze_bid_bid_revision_path(@bid, @rev)
    expect(@rev.reload).to be_frozen
    get export_json_bid_bid_revision_path(@bid, @rev)
    budget = JSON.parse(response.body)
    expect(budget["winning_budget"]).to be(true)
    expect(budget.dig("summary", "total_bid_price")).to eq("7318.18")
    template = as_tenant(tenant) do
      kit.proposal_templates.create!(code: "BID", name: "Offer", template_version: 1, body_html: "<p>{{ project_name }} {{ total_bid_price }}</p>")
    end
    post bid_bid_revision_proposal_artifacts_path(@bid, @rev), params: { proposal_template_id: template.id }
    artifact = as_tenant(tenant) { @rev.proposal_artifacts.last }
    expect(artifact.rendered_html).to include("Oak Street Utilities 7318.18")
    expect(artifact.pdf).to be_attached
    post @url, params: { edit: { operation: "item" } }, as: :json
    expect(response.status).to eq(423)
  end

  it "copies a whole subtree, moves siblings, and deletes only the confirmed copy" do
    original = item("W", "Water")
    develop(original)
    copy = edit("copy", kind: "bid_item", id: original["record_id"], owner_item_no: "W2")
    expect(@grid["summary"]["direct_cost"]).to eq("3400.00")
    edit("up", kind: "bid_item", id: copy["record_id"])
    expect(@grid["rows"].first["id"]).to eq(copy["id"])
    edit("delete", kind: "bid_item", id: copy["record_id"], confirm: copy["record_id"].to_s)
    expect(@grid["rows"].size).to eq(6)
    expect(@grid["summary"]["direct_cost"]).to eq("1700.00")
  end

  it "copies editable crew members without modifying the pinned crew and clears the last indirect" do
    crew = as_tenant(tenant) do
      resource = kit.resources.create!(code: "OP", description: "Operator", resource_class: "labor", base_rate: "30")
      team = kit.crews.create!(code: "PIPE", description: "Pipe crew")
      team.crew_members.create!(resource: resource, qty: "2", utilization_factor: "1")
      team
    end
    water = item("W", "Water main")
    activity = edit("activity", parent_id: water["record_id"], description: "Install", qty: "100",
      unit: "LF", calc_mode: "fixed_hours", duration_hours: "4")
    edit("crew", crew_id: crew.id, parent_id: activity["record_id"])
    expect(@grid["summary"]["direct_cost"]).to eq("240.00")
    member = @grid["rows"].last
    expect(member["lineage"]).to eq("pinned_kit")
    patch bid_bid_revision_grid_path(@bid, @rev), headers: { "X-Grid-Version" => @grid["grid_version"] },
          params: { patches: [ { kind: member["kind"], id: member["record_id"], field: "qty", value: "3" } ] }, as: :json
    @grid = response.parsed_body
    expect(@grid["summary"]["direct_cost"]).to eq("360.00")
    expect(as_tenant(tenant) { crew.crew_members.first.qty }).to eq(BigDecimal("2"))
    mob = edit("item", owner_item_no: "M", description: "Mobilization", item_type: "indirect",
      qty: "1", unit: "LS", lump_amount: "35")
    expect(@grid["rows"].first["spread_allocation"]).to eq("35.00")
    edit("delete", kind: mob["kind"], id: mob["record_id"], confirm: mob["record_id"].to_s)
    expect(@grid["rows"].first["spread_allocation"]).to eq("0.00")
    expect(as_tenant(tenant) { @rev.spread_allocations.count }).to eq(0)
  end

  it "rejects foreign parents, missing confirmation and an invalid bond without partial changes" do
    water = item("W", "Water")
    other = as_tenant(tenant) do
      other_bid = Bids::Creator.call!(tenant: tenant, name: "Separate", kit_revision: kit)
      other_bid.bid_revisions.first.bid_items.create!(owner_item_no: "Z", description: "Other", qty: "1", unit: "LS")
    end
    [
      { operation: "activity", parent_id: other.id, description: "Cross bid", qty: "1", unit: "LS", calc_mode: "direct_qty" },
      { operation: "delete", kind: water["kind"], id: water["record_id"] },
      { operation: "pricing", spread_method: "pro_rata_cost", bond_mode: "flat", bond_rate: "1" }
    ].each do |edit|
      post @url, params: { edit: edit }, headers: { "X-Grid-Version" => @grid["grid_version"] }, as: :json
      expect(response.status).to eq(422)
    end
    as_tenant(tenant) do
      expect(@rev.bid_items.count).to eq(1)
      expect(other.activities.count).to eq(0)
      expect(@rev.reload.bond_tiers).to eq(Bids::Creator::DEFAULT_BOND_TIERS)
    end
  end

  it "requires a version and denies viewers" do
    post @url, params: { edit: { operation: "item" } }, as: :json
    expect(response.status).to eq(409)
    sign_in_as(create_user!(tenant: tenant, role: "viewer"))
    post @url, params: { edit: { operation: "item" } }, as: :json
    expect(response.status).to eq(403)
  end
end
