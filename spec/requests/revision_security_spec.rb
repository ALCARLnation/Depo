# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Revision authorization and atomicity", type: :request do
  let(:tenant) { create_tenant! }
  let(:writer) { create_user!(tenant: tenant) }
  let(:viewer) { create_user!(tenant: tenant, role: "viewer") }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Water", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }
  let(:review) do
    as_tenant(tenant) do
      revision.estimate_assist_runs.create!(requested_by: writer, status: "completed", run_type: "proposal_prose",
        suggestions: [ { "code" => "prose_draft", "inclusions" => [ "Water main" ] } ])
    end
  end
  let(:offer) do
    as_tenant(tenant) do
      head = KitRevision.create!(version: kit.version + 1, status: "published")
      revision.kit_upgrade_offers.create!(from_kit_revision: kit, to_kit_revision: head, offered_by: admin)
    end
  end
  let(:item) do
    as_tenant(tenant) do
      revision.bid_items.create!(owner_item_no: "1", description: "Pipe", unit: "LF", qty: "10", item_type: "direct")
    end
  end

  it "denies viewer Assist writes, upgrade decisions and proposal creation before parsing inputs" do
    sign_in_as(viewer)
    paths = [
      bid_bid_revision_estimate_assist_runs_path(bid, revision),
      dismiss_estimate_assist_run_path(review),
      apply_suggestion_estimate_assist_run_path(review),
      accept_kit_upgrade_offer_path(offer),
      decline_kit_upgrade_offer_path(offer),
      kit_change_proposals_path
    ]
    paths.each do |path|
      post path, params: { run_type: "outlier_scan", suggestion_index: 0 }
      expect(response).to redirect_to(root_path)
    end
    get new_kit_change_proposal_path
    expect(response).to redirect_to(root_path)
    get estimate_assist_run_path(review)
    expect(response.body).not_to include("Apply prose")
    expect(response.body).not_to include("Dismiss suggestions")
    as_tenant(tenant) do
      expect(review.reload).to be_completed
      expect(offer.reload).to be_pending
      expect(revision.estimate_assist_runs.count).to eq(1)
      expect(revision.reload.bid_summary).to be_nil
    end
  end

  it "does not materialize totals on viewer summary or export reads" do
    sign_in_as(viewer)
    [ summary_bid_bid_revision_path(bid, revision), export_bid_bid_revision_path(bid, revision),
      export_json_bid_bid_revision_path(bid, revision) ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
    end
    as_tenant(tenant) { expect(revision.reload.bid_summary).to be_nil }
  end

  it "rejects a foreign tenant's run and grid identifiers" do
    sign_in_as(create_user!(tenant: create_tenant!))
    post dismiss_estimate_assist_run_path(review)
    expect(response).to have_http_status(:not_found)
    patch bid_bid_revision_grid_path(bid, revision),
          params: { patches: [ { kind: "bid_item", id: item.id, field: "qty", value: "99" } ] }, as: :json
    expect(response).to have_http_status(:not_found)
    expect(item.reload.qty).to eq(BigDecimal("10"))
    expect(review.reload).to be_completed
  end

  it "rejects frozen prose and stale edits without consuming the suggestion" do
    sign_in_as(writer)
    item
    review
    as_tenant(tenant) do
      BidRevision.find(revision.id).freeze!(by: writer)
      expect {
        Bids::BatchPatch.call!(bid_revision: revision, patches: [
          { "kind" => "bid_item", "id" => item.id, "field" => "qty", "value" => "99" }
        ])
      }.to raise_error(Bids::FrozenError)
    end
    post apply_suggestion_estimate_assist_run_path(review), params: { suggestion_index: 0 }
    expect(flash[:alert]).to match(/frozen/)
    as_tenant(tenant) do
      expect(revision.reload.bid_summary.proposal_inclusions).to be_blank
      expect(review.reload.suggestions.first).not_to have_key("applied_at")
      expect(item.reload.qty).to eq(BigDecimal("10"))
    end
  end

  it "rejects duplicate application from a stale review and malformed indices" do
    sign_in_as(writer)
    stale = review
    post apply_suggestion_estimate_assist_run_path(review), params: { suggestion_index: "-1" }
    expect(flash[:alert]).to match(/invalid/)
    as_tenant(tenant) do
      EstimateAssist::ApplyProse.call!(run: EstimateAssistRun.find(review.id), suggestion_index: 0, by: writer)
      expect {
        EstimateAssist::ApplyProse.call!(run: stale, suggestion_index: 0, by: writer)
      }.to raise_error(ArgumentError, /already applied/)
    end
  end

  it "rejects a second workstation save based on stale data" do
    sign_in_as(writer)
    path = bid_bid_revision_grid_path(bid, revision)
    get path, as: :json
    headers = { "X-Grid-Version" => response.parsed_body.fetch("grid_version") }
    [ "15", "20" ].each do |qty|
      patch path, headers: headers, params: { patches: [
        { kind: "bid_item", id: item.id, field: "qty", value: qty }
      ] }, as: :json
      expect(response.status).to eq(qty == "15" ? 200 : 409)
    end
    expect(item.reload.qty).to eq(BigDecimal("15"))
  end

  it "rolls back the first patch on failure of a later patch" do
    sign_in_as(writer)
    patch bid_bid_revision_grid_path(bid, revision), params: { patches: [
      { kind: "bid_item", id: item.id, field: "qty", value: "99" },
      { kind: "bid_item", id: item.id, field: "qty", value: "invalid" }
    ] }, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(item.reload.qty).to eq(BigDecimal("10"))
  end

  it "requires the award workflow and blocks quote changes after submission" do
    sign_in_as(writer)
    package = as_tenant(tenant) { revision.quote_packages.create!(name: "Boring") }
    path = bid_bid_revision_quote_package_quotes_path(bid, revision, package)
    post path, params: { quote: { vendor_name: "Sub", amount: "125", status: "awarded" } }
    expect(response).to have_http_status(:unprocessable_content)
    quote = as_tenant(tenant) do
      expect(package.quotes.count).to eq(0)
      package.quotes.create!(vendor_name: "Sub", bid_revision: revision, amount: "125")
    end
    item
    as_tenant(tenant) { revision.freeze!(by: writer) }
    post path, params: { quote: { vendor_name: "Other", amount: "100", status: "received" } }
    expect(response).to have_http_status(:locked)
    post bid_bid_revision_quote_packages_path(bid, revision), params: { quote_package: { name: "Late" } }
    expect(response).to have_http_status(:locked)
    [ award_bid_bid_revision_quote_package_quote_path(bid, revision, package, quote),
      reject_bid_bid_revision_quote_package_quote_path(bid, revision, package, quote) ].each do |url|
      post url, params: { decision_reason: "Changed" }
      expect(flash[:alert]).to match(/frozen/)
      expect(quote.reload.status).to eq("received")
    end
  end
end
