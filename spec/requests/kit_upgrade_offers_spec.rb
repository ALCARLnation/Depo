# frozen_string_literal: true

require "rails_helper"

RSpec.describe "KitUpgradeOffers", type: :request do
  it "lets an admin offer an upgrade and an estimator accept it" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    estimator = create_user!(tenant: tenant, role: "estimator")
    revision = nil
    kit_v1 = nil

    as_tenant(tenant) do
      kit_v1 = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Req Upgrade", kit_revision: kit_v1)
      revision = bid.bid_revisions.first
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Mass", qty: "50",
        unit: "CY", item_type: "direct", position: 0
      )
      Bids::AssemblyInserter.call!(
        bid_revision: revision,
        bid_item: item,
        assembly: kit_v1.assemblies.find_by!(code: "ASM-MASS-EX")
      )

      resource = kit_v1.resources.find_by!(code: "EX-336")
      KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: kit_v1,
        author_type: "user",
        author_user: admin,
        title: "Head bump",
        rationale: "test",
        evidence_refs: [],
        diff_set: [ {
          "op" => "update_resource_rate",
          "code" => "EX-336",
          "operating_rate" => "220.0000",
          "before_operating_rate" => Bids::DecimalFormat.call(resource.operating_rate)
        } ]
      ).approve!(by: admin)
    end

    sign_in_as(admin)
    post bid_bid_revision_kit_upgrade_offers_path(revision.bid, revision)
    expect(response).to redirect_to(%r{/kit_upgrade_offers/\d+})
    offer = KitUpgradeOffer.unscoped_for_tenant(tenant).pending.last
    expect(offer).to be_present
    expect(revision.reload.kit_revision_id).to eq(kit_v1.id)

    sign_in_as(estimator)
    post accept_kit_upgrade_offer_path(offer)
    expect(response).to redirect_to(bid_bid_revision_path(revision.bid, revision))
    expect(offer.reload).to be_accepted
    expect(revision.reload.kit_revision.version).to be > kit_v1.version
  end
end
