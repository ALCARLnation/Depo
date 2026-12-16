# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Bids grid contract" do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "Contract Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  it "exposes sold and balanced unit price columns on bid item rows" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "10.0",
        unit: "CY", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Excavate", qty: "10.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "5.0", position: 0
      )
      activity.activity_resources.create!(
        tenant: tenant, resource_code: "LB-01", resource_class: "labor",
        qty: "1.0", utilization_factor: "1.0", base_rate: "50.0000",
        ownership_rate: "0", operating_rate: "0", standby_rate: "0",
        rate_source_lineage: "bid_override", position: 0
      )
      revision.recalculate!
      item.reload
      item.update!(sold_unit_price: item.balanced_unit_price + BigDecimal("1.0000"))
      revision.recalculate!

      payload = Bids::GridSerializer.call(revision.reload)
      ids = payload[:columns].map { |c| c[:id] }
      expect(ids).to include("sold_unit_price", "balanced_unit_price")
      row = payload[:rows].find { |r| r[:id] == "bid_item:#{item.id}" }
      expect(row[:sold_unit_price]).to be_present
      expect(row[:balanced_unit_price]).to be_present
      expect(row[:editable]).to include("sold_unit_price")
      expect(row[:editable]).not_to include("balanced_unit_price")
      expect(payload[:summary][:unbalanced_adjustments]).to eq("10.00")
    end
  end

  it "exposes equipment rates, effective rate, and rationale on resource rows" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "10.0",
        unit: "CY", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Excavate", qty: "10.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "5.0",
        rationale_note: "tight trench", position: 0
      )
      ar = activity.activity_resources.create!(
        tenant: tenant, resource_code: "EX-336", resource_class: "equipment",
        qty: "1.0", utilization_factor: "1.0", base_rate: "0.0",
        ownership_rate: "85.0000", operating_rate: "55.0000", standby_rate: "40.0000",
        use_standby: false, rate_source_lineage: "pinned_kit",
        rationale_note: "kit rate", position: 0
      )

      payload = Bids::GridSerializer.call(revision)
      row = payload[:rows].find { |r| r[:id] == "activity_resource:#{ar.id}" }
      expect(row[:ownership_rate]).to eq("85.0000")
      expect(row[:operating_rate]).to eq("55.0000")
      expect(row[:standby_rate]).to eq("40.0000")
      expect(row[:use_standby]).to eq(false)
      expect(row[:base_rate]).to eq("140.0000") # ownership + operating
      expect(row[:rationale_note]).to eq("kit rate")
      expect(payload[:rows].find { |r| r[:kind] == "activity" }[:rationale_note]).to eq("tight trench")
      expect(payload[:columns].map { |c| c[:id] }).to include("standby_rate")
      expect(payload[:hidden_columns]).to eq([])
    end
  end

  it "filters columns using the resolved workspace hidden_columns" do
    as_tenant(tenant) do
      WorkspaceProfile.create!(
        tenant: tenant,
        scope: "user",
        user_id: admin.id,
        settings: { "hidden_columns" => [ "standby_rate", "label" ] }
      )

      payload = Bids::GridSerializer.call(revision, user: admin, tenant: tenant)
      ids = payload[:columns].map { |c| c[:id] }
      expect(ids).to include("label")
      expect(ids).not_to include("standby_rate")
      expect(payload[:hidden_columns]).to eq([ "standby_rate" ])
    end
  end

  it "exposes resolved workspace hotkeys" do
    as_tenant(tenant) do
      WorkspaceProfile.create!(
        tenant: tenant,
        scope: "user",
        user_id: admin.id,
        settings: { "hotkeys" => { "ctrl+d" => "duplicate" } }
      )

      payload = Bids::GridSerializer.call(revision, user: admin, tenant: tenant)
      expect(payload[:hotkeys]).to eq({ "ctrl+d" => "duplicate" })
    end
  end


  it "exposes kit_production_rate and conditional_highlights for assembled activities" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "10.0",
        unit: "CY", item_type: "direct", position: 0
      )
      assembly = kit.assemblies.find_by!(code: "ASM-MASS-EX")
      Bids::AssemblyInserter.call!(bid_revision: revision, bid_item: item, assembly: assembly)
      activity = revision.reload.bid_items.first.activities.order(:id).first
      activity.update!(production_rate: "999.0000")

      WorkspaceProfile.create!(
        tenant: tenant,
        scope: "user",
        user_id: admin.id,
        settings: {
          "conditional_highlights" => [
            { "field" => "production_rate", "op" => "pct_off_kit", "threshold" => "15" }
          ]
        }
      )

      payload = Bids::GridSerializer.call(revision.reload, user: admin, tenant: tenant)
      row = payload[:rows].find { |r| r[:id] == "activity:#{activity.id}" }
      expect(row[:kit_production_rate]).to be_present
      expect(payload[:conditional_highlights].first["op"]).to eq("pct_off_kit")
    end
  end

  it "marks lineage activity_override when any rate field is patched" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "10.0",
        unit: "CY", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Excavate", qty: "10.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "5.0", position: 0
      )
      ar = activity.activity_resources.create!(
        tenant: tenant, resource_code: "EX-336", resource_class: "equipment",
        qty: "1.0", utilization_factor: "1.0", base_rate: "0.0",
        ownership_rate: "85.0000", operating_rate: "55.0000", standby_rate: "40.0000",
        rate_source_lineage: "pinned_kit", position: 0
      )

      Bids::BatchPatch.call!(
        bid_revision: revision,
        patches: [ { "kind" => "activity_resource", "id" => ar.id, "field" => "operating_rate", "value" => "60.0000" } ]
      )
      expect(ar.reload.rate_source_lineage).to eq("activity_override")
      expect(ar.operating_rate).to eq(BigDecimal("60.0000"))
    end
  end

  it "emits a non-blocking rationale_prompt when a rate moves more than 10%" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "10.0",
        unit: "CY", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Excavate", qty: "10.0", unit: "CY",
        calc_mode: "production", production_rate: "100.0000",
        position: 0
      )
      ar = activity.activity_resources.create!(
        tenant: tenant, resource_code: "EX-336", resource_class: "equipment",
        qty: "1.0", utilization_factor: "1.0", base_rate: "0.0",
        ownership_rate: "85.0000", operating_rate: "55.0000", standby_rate: "40.0000",
        rate_source_lineage: "pinned_kit", position: 0
      )

      payload = Bids::BatchPatch.call!(
        bid_revision: revision,
        patches: [
          { "kind" => "activity_resource", "id" => ar.id, "field" => "operating_rate", "value" => "80.0000" },
          { "kind" => "activity", "id" => activity.id, "field" => "production_rate", "value" => "130.0000" }
        ]
      )
      expect(ar.reload.operating_rate).to eq(BigDecimal("80.0000"))
      expect(activity.reload.production_rate).to eq(BigDecimal("130.0000"))
      prompts = payload[:rationale_prompts]
      expect(prompts.size).to eq(2)
      expect(prompts.map { |p| p[:field] }).to contain_exactly("operating_rate", "production_rate")
      expect(prompts.first[:message]).to match(/>10%/)
    end
  end

  it "skips rationale_prompt when override is within 10% or rationale already present" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "10.0",
        unit: "CY", item_type: "direct", position: 0
      )
      ar = item.activities.create!(
        tenant: tenant, description: "Excavate", qty: "10.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "5.0", position: 0
      ).activity_resources.create!(
        tenant: tenant, resource_code: "EX-336", resource_class: "equipment",
        qty: "1.0", utilization_factor: "1.0", base_rate: "0.0",
        ownership_rate: "85.0000", operating_rate: "55.0000", standby_rate: "40.0000",
        rate_source_lineage: "pinned_kit", rationale_note: "already noted", position: 0
      )

      small = Bids::BatchPatch.call!(
        bid_revision: revision,
        patches: [ { "kind" => "activity_resource", "id" => ar.id, "field" => "operating_rate", "value" => "58.0000" } ]
      )
      expect(small[:rationale_prompts]).to eq([])

      ar.update!(operating_rate: "55.0000")
      noted = Bids::BatchPatch.call!(
        bid_revision: revision,
        patches: [ { "kind" => "activity_resource", "id" => ar.id, "field" => "operating_rate", "value" => "80.0000" } ]
      )
      expect(noted[:rationale_prompts]).to eq([])
    end
  end
end
