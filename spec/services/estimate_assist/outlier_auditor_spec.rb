# frozen_string_literal: true

require "rails_helper"

RSpec.describe EstimateAssist::OutlierAuditor do
  it "flags zero-dollar direct items and missing mob" do
    tenant = create_tenant!
    create_user!(tenant: tenant, role: "estimator")
    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "Demo Job", status: "open")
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
        description: "Earthwork",
        qty: "100",
        unit: "CY",
        item_type: "direct",
        direct_cost: "0",
        position: 0
      )
      item.activities.create!(
        tenant: tenant,
        description: "Excavate",
        qty: "100",
        unit: "CY",
        calc_mode: "production",
        production_rate: "50",
        position: 0
      )

      suggestions = described_class.call(revision)
      codes = suggestions.map { |s| s["code"] }
      expect(codes).to include("zero_dollar_item", "missing_mob", "missing_demob")
    end
  end
end
