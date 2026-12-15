# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bids::AssemblyInserter do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin", name: "Admin") }
  let(:kit) do
    as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) }
  end
  let(:bid) do
    as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Asm Bid", kit_revision: kit) }
  end
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "copies assembly activities with pinned_kit lineage" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "20", description: "Storm", qty: "200.0000",
        unit: "LF", item_type: "direct", position: 0
      )
      assembly = kit.assemblies.find_by!(code: "ASM-RCP-18")
      payload = described_class.call!(bid_revision: revision, bid_item: item, assembly: assembly)

      activity = item.activities.reload.first
      expect(activity).to be_present
      expect(activity.assembled_from_id).to eq(assembly.id)
      expect(activity.activity_resources.count).to be > 0
      expect(activity.activity_resources.map(&:rate_source_lineage).uniq).to eq([ "pinned_kit" ])
      expect(payload[:rows].any? { |r| r[:lineage] == "pinned_kit" }).to eq(true)
    end
  end
end
