# frozen_string_literal: true

require "rails_helper"

RSpec.describe "EstimateAssistRuns", type: :request do
  it "runs outlier_scan and shows suggestions" do
    tenant = create_tenant!
    user = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil

    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "Assist Job", status: "open")
      revision = bid.bid_revisions.create!(
        tenant: tenant,
        revision_number: 1,
        status: "draft",
        markup_pct: "0.12",
        spread_method: "pro_rata_cost",
        burden_snapshot: {},
        bond_tiers: [],
        shift_calendars: {}
      )
      item = revision.bid_items.create!(
        tenant: tenant,
        owner_item_no: "10",
        description: "Pipe",
        qty: "1",
        unit: "EA",
        item_type: "direct",
        direct_cost: "0",
        position: 0
      )
      item.activities.create!(tenant: tenant, description: "Install", qty: "1", unit: "EA", calc_mode: "fixed_hours", position: 0)
    end

    sign_in_as(user)
    post bid_bid_revision_estimate_assist_runs_path(bid, revision), params: { run_type: "outlier_scan" }
    expect(response).to redirect_to(%r{/estimate_assist_runs/\d+})
    follow_redirect!
    expect(response.body).to match(/missing_mob|zero_dollar/)
  end

  it "links expired_quote suggestions to the quote package" do
    tenant = create_tenant!
    user = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil
    package = nil

    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "Expired Assist Job", status: "open")
      revision = bid.bid_revisions.create!(
        tenant: tenant,
        revision_number: 1,
        status: "draft",
        markup_pct: "0.12",
        spread_method: "pro_rata_cost",
        burden_snapshot: {},
        bond_tiers: [],
        shift_calendars: {}
      )
      package = revision.quote_packages.create!(tenant: tenant, name: "Haul", scope_description: "Trucking")
      package.quotes.create!(
        tenant: tenant,
        bid_revision: revision,
        vendor_name: "Stale Haul",
        amount: "1000.00",
        status: "received",
        valid_until: Date.current - 3
      )
    end

    sign_in_as(user)
    post bid_bid_revision_estimate_assist_runs_path(bid, revision), params: { run_type: "outlier_scan" }
    follow_redirect!
    expect(response.body).to include("expired_quote")
    expect(response.body).to include("Open quote package")
    expect(response.body).to include(bid_bid_revision_quote_package_path(bid, revision, package))
  end

  it "links zero_dollar / production suggestions to the bid grid" do
    tenant = create_tenant!
    user = create_user!(tenant: tenant, role: "estimator")
    bid = nil
    revision = nil
    item = nil

    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "Grid Link Assist Job", status: "open")
      revision = bid.bid_revisions.create!(
        tenant: tenant,
        revision_number: 1,
        status: "draft",
        markup_pct: "0.12",
        spread_method: "pro_rata_cost",
        burden_snapshot: {},
        bond_tiers: [],
        shift_calendars: {}
      )
      item = revision.bid_items.create!(
        tenant: tenant,
        owner_item_no: "10",
        description: "Pipe",
        qty: "1",
        unit: "EA",
        item_type: "direct",
        direct_cost: "0",
        position: 0
      )
      item.activities.create!(
        tenant: tenant,
        description: "Install",
        qty: "1",
        unit: "EA",
        calc_mode: "fixed_hours",
        position: 0
      )
    end

    sign_in_as(user)
    post bid_bid_revision_estimate_assist_runs_path(bid, revision), params: { run_type: "outlier_scan" }
    follow_redirect!
    expect(response.body).to include("zero_dollar_item")
    expect(response.body).to include("Open in grid")
    expect(response.body).to include(
      bid_bid_revision_path(bid, revision, focus_bid_item_id: item.id)
    )
  end
end
