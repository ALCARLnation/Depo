# frozen_string_literal: true

require "rails_helper"

RSpec.describe "rationale columns" do
  it "persists rationale_note and rationale_tags on Activity and ActivityResource" do
    tenant = create_tenant!
    as_tenant(tenant) do
      bid = Bid.create!(tenant: tenant, name: "R", status: "open")
      revision = bid.bid_revisions.create!(
        tenant: tenant, revision_number: 1, markup_pct: "0",
        burden_snapshot: {}, bond_tiers: [], shift_calendars: {
          "day" => { "default_shift_hrs" => "8", "st_hrs_per_shift" => "8", "ot_hrs_per_shift" => "0" }
        }
      )
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "1", unit: "EA", item_type: "direct"
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Dig", qty: "1", unit: "EA", calc_mode: "fixed_hours",
        duration_hours: "1", shift_calendar_key: "day",
        rationale_note: "tight access", rationale_tags: [ "tight_access", "wet_soil" ]
      )
      ar = activity.activity_resources.create!(
        tenant: tenant, resource_code: "LAB", resource_class: "labor", qty: "1",
        base_rate: "30", rationale_note: "override >10%", rationale_tags: [ "union_rule" ]
      )

      expect(activity.reload.rationale_tags).to eq(%w[tight_access wet_soil])
      expect(ar.reload.rationale_note).to eq("override >10%")

      summary = revision.create_bid_summary!(
        tenant: tenant,
        strategy_notes: "Win with curb alternate",
        unbalance_rationale: "Front-load mob"
      )
      expect(summary.strategy_notes).to include("curb")
      expect(summary.unbalance_rationale).to include("Front-load")
    end
  end
end
