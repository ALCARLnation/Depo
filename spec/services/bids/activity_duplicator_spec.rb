# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bids::ActivityDuplicator do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Dup Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "duplicates an activity and its resources then recalculates" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "10.0",
        unit: "CY", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Excavate", qty: "10.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "5.0", key: "exc", position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "SUB-01", resource_class: "subcontract",
        qty: "1.0", utilization_factor: "1.0", base_rate: "100.0000",
        rate_source_lineage: "bid_override", position: 0
      )
      revision.recalculate!
      before_count = item.activities.count

      payload = described_class.call!(bid_revision: revision, activity_id: activity.id)
      expect(item.activities.reload.count).to eq(before_count + 1)
      copy = item.activities.order(:position).last
      expect(copy.description).to include("(copy)")
      expect(copy.activity_resources.count).to eq(1)
      expect(copy.activity_resources.first.resource_code).to eq("SUB-01")
      expect(payload[:rows].any? { |r| r[:id] == "activity:#{copy.id}" }).to eq(true)
    end
  end

  it "raises when the revision is frozen" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "1",
        unit: "EA", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Work", qty: "1", unit: "EA",
        calc_mode: "fixed_hours", duration_hours: "1", position: 0
      )
      revision.freeze!(by: admin)
      expect {
        described_class.call!(bid_revision: revision, activity_id: activity.id)
      }.to raise_error(Bids::FrozenError)
    end
  end
end
