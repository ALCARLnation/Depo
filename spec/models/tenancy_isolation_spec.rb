# frozen_string_literal: true

require "rails_helper"

RSpec.describe "tenant isolation" do
  it "scopes kit revisions to Current.tenant" do
    a = create_tenant!(slug: "tenant-a", name: "A")
    b = create_tenant!(slug: "tenant-b", name: "B")
    owner_a = create_user!(tenant: a, role: "owner")
    owner_b = create_user!(tenant: b, role: "owner")

    as_tenant(a) { Seeds::DefaultCivilKit.seed!(tenant: a, published_by: owner_a) }
    as_tenant(b) { Seeds::DefaultCivilKit.seed!(tenant: b, published_by: owner_b) }

    as_tenant(a) do
      expect(KitRevision.published.count).to eq(1)
      expect(KitRevision.published.first.tenant_id).to eq(a.id)
      expect(CostCode.count).to be > 0
      expect(CostCode.pluck(:tenant_id).uniq).to eq([ a.id ])
    end

    as_tenant(b) do
      expect(KitRevision.published.first.tenant_id).to eq(b.id)
      expect(Resource.pluck(:tenant_id).uniq).to eq([ b.id ])
    end
  end

  it "fail-closes TenantScoped queries when Current.tenant is nil" do
    tenant = create_tenant!(slug: "fail-closed", name: "Fail Closed Co")
    admin = create_user!(tenant: tenant, role: "admin")

    as_tenant(tenant) do
      kit = Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin)
      bid = Bids::Creator.call!(tenant: tenant, name: "Scoped Bid", kit_revision: kit)
      rev = bid.bid_revisions.first
      item = rev.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Item", qty: "1.0",
        unit: "EA", item_type: "direct", position: 0
      )
      item.activities.create!(
        tenant: tenant, description: "Act", qty: "1.0", unit: "EA",
        calc_mode: "fixed_hours", duration_hours: "1.0", position: 0
      )
    end

    Current.tenant = nil
    expect(Bid.count).to eq(0)
    expect(KitRevision.count).to eq(0)
    expect(Activity.count).to eq(0)
    expect(Bid.all).to be_empty
    expect(KitRevision.all).to be_empty
    expect(Activity.all).to be_empty
  end
end

