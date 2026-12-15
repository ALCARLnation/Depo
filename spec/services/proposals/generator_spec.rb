# frozen_string_literal: true

require "rails_helper"

RSpec.describe Proposals::Generator do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Prop Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "requires a frozen revision and attaches HTML + PDF" do
    as_tenant(tenant) do
      expect {
        described_class.call!(bid_revision: revision)
      }.to raise_error(ArgumentError, /frozen/)

      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Item", qty: "1.0",
        unit: "LS", item_type: "direct", position: 0
      )
      Bids::Freezer.call!(bid_revision: revision, by: admin)

      artifact = described_class.call!(
        bid_revision: revision.reload,
        inclusions: "Storm drain as shown",
        exclusions: "Rock excavation"
      )

      expect(artifact.rendered_html).to include(tenant.name)
      expect(artifact.rendered_html).to include("Storm drain as shown")
      expect(artifact.pdf).to be_attached
      expect(artifact.data_snapshot["frozen_at"]).to be_present
      expect(artifact.template_version).to be_present
    end
  end
end
