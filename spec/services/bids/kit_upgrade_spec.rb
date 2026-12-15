# frozen_string_literal: true

require "rails_helper"

RSpec.describe Bids::KitUpgrade do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }

  it "previews per-item impact, rematerializes pinned_kit rates on accept, and leaves overrides alone" do
    as_tenant(tenant) do
      kit_v1 = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Upgrade Bid", kit_revision: kit_v1)
      revision = bid.bid_revisions.first
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "10", description: "Excavate", qty: "100",
        unit: "CY", item_type: "direct", position: 0
      )
      assembly = kit_v1.assemblies.find_by!(code: "ASM-MASS-EX")
      Bids::AssemblyInserter.call!(bid_revision: revision, bid_item: item, assembly: assembly)

      pinned = item.activities.flat_map(&:activity_resources).select { |ar| ar.rate_source_lineage == "pinned_kit" }
      expect(pinned).not_to be_empty
      override = pinned.first
      override.update!(rate_source_lineage: "activity_override", operating_rate: "999.0000")

      resource = kit_v1.resources.find_by!(code: "EX-336")
      bump = KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: kit_v1,
        author_type: "user",
        author_user: admin,
        title: "Bump excavator",
        rationale: "test",
        evidence_refs: [],
        diff_set: [ {
          "op" => "update_resource_rate",
          "code" => "EX-336",
          "operating_rate" => "250.0000",
          "before_operating_rate" => Bids::DecimalFormat.call(resource.operating_rate)
        } ]
      )
      kit_v2 = bump.approve!(by: admin)

      offer = described_class.offer!(bid_revision: revision.reload, by: admin)
      expect(offer).to be_pending
      expect(offer.from_kit_revision).to eq(kit_v1)
      expect(offer.to_kit_revision).to eq(kit_v2)
      expect(offer.item_impacts).not_to be_empty
      expect(revision.reload.kit_revision).to eq(kit_v1)

      described_class.accept!(offer: offer, by: admin)
      expect(offer.reload).to be_accepted
      expect(revision.reload.kit_revision).to eq(kit_v2)

      override.reload
      expect(override.rate_source_lineage).to eq("activity_override")
      expect(override.operating_rate).to eq(BigDecimal("999.0000"))

      rematerialized = ActivityResource.joins(activity: :bid_item)
        .where(bid_items: { bid_revision_id: revision.id }, rate_source_lineage: "pinned_kit", resource_code: "EX-336")
      rematerialized.find_each do |ar|
        expect(ar.operating_rate).to eq(BigDecimal("250.0000"))
      end
    end
  end

  it "declines without changing the pin" do
    as_tenant(tenant) do
      kit_v1 = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Decline Bid", kit_revision: kit_v1)
      revision = bid.bid_revisions.first

      resource = kit_v1.resources.find_by!(code: "EX-336")
      bump = KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: kit_v1,
        author_type: "user",
        author_user: admin,
        title: "Bump for decline",
        rationale: "test",
        evidence_refs: [],
        diff_set: [ {
          "op" => "update_resource_rate",
          "code" => "EX-336",
          "operating_rate" => "210.0000",
          "before_operating_rate" => Bids::DecimalFormat.call(resource.operating_rate)
        } ]
      )
      bump.approve!(by: admin)

      offer = described_class.offer!(bid_revision: revision.reload, by: admin)
      described_class.decline!(offer: offer, by: admin)
      expect(offer.reload).to be_declined
      expect(revision.reload.kit_revision).to eq(kit_v1)
    end
  end
end
