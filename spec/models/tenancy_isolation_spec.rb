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
end
