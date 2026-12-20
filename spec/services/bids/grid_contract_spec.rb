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

  it "exposes read-only spread_allocation on bid item and activity rows" do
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
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "GC", description: "Standby", qty: "1.0",
        unit: "LS", item_type: "indirect", lump_amount: "100.00", position: 1
      )
      revision.recalculate!

      payload = Bids::GridSerializer.call(revision.reload)
      expect(payload[:columns].map { |c| c[:id] }).to include("spread_allocation")
      item_row = payload[:rows].find { |r| r[:id] == "bid_item:#{item.id}" }
      act_row = payload[:rows].find { |r| r[:id] == "activity:#{activity.id}" }
      expect(item_row[:spread_allocation]).to eq(Bids::DecimalFormat.call(item.reload.spread_allocation, 2))
      expect(act_row[:spread_allocation]).to eq(Bids::DecimalFormat.call(activity.reload.spread_allocation, 2))
      expect(item_row[:editable]).not_to include("spread_allocation")
      expect(act_row[:editable]).not_to include("spread_allocation")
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
      expect(row[:utilization_factor]).to eq("1.0000")
      expect(row[:waste_pct]).to be_present
      expect(row[:base_rate]).to eq("140.0000") # ownership + operating
      expect(row[:rationale_note]).to eq("kit rate")
      expect(payload[:rows].find { |r| r[:kind] == "activity" }[:rationale_note]).to eq("tight trench")
      expect(payload[:columns].map { |c| c[:id] }).to include(
        "standby_rate", "use_standby", "utilization_factor", "waste_pct"
      )
      expect(row[:editable]).to include("use_standby", "utilization_factor", "waste_pct")
      expect(payload[:hidden_columns]).to eq([])
    end
  end

  it "batch-patches utilization_factor and scales equipment extended cost" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "10.0",
        unit: "CY", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Excavate", qty: "10.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "10.0", position: 0
      )
      ar = activity.activity_resources.create!(
        tenant: tenant, resource_code: "EX-336", resource_class: "equipment",
        qty: "1.0", utilization_factor: "1.0", base_rate: "0.0",
        ownership_rate: "50.0000", operating_rate: "50.0000", standby_rate: "0",
        use_standby: false, rate_source_lineage: "pinned_kit", position: 0
      )
      revision.recalculate!
      before_ext = ar.reload.extended_cost

      result = Bids::BatchPatch.call!(
        bid_revision: revision.reload,
        patches: [ {
          "kind" => "activity_resource", "id" => ar.id,
          "field" => "utilization_factor", "value" => "0.5000"
        } ]
      )
      expect(ar.reload.utilization_factor).to eq(BigDecimal("0.5000"))
      expect(ar.extended_cost).to eq((before_ext / 2).round(2))
      row = result[:rows].find { |r| r[:id] == "activity_resource:#{ar.id}" }
      expect(row[:utilization_factor]).to eq("0.5000")
    end
  end

  it "exposes and batch-patches duration_hours for fixed_hours activities" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Dig", qty: "1.0",
        unit: "LS", item_type: "direct", position: 0
      )
      activity = item.activities.create!(
        tenant: tenant, description: "Standby dig", qty: "1.0", unit: "LS",
        calc_mode: "fixed_hours", duration_hours: "4.0", position: 0
      )
      ar = activity.activity_resources.create!(
        tenant: tenant, resource_code: "EX-336", resource_class: "equipment",
        qty: "1.0", utilization_factor: "1.0", base_rate: "0.0",
        ownership_rate: "50.0000", operating_rate: "50.0000", standby_rate: "0",
        use_standby: false, rate_source_lineage: "pinned_kit", position: 0
      )
      revision.recalculate!
      before_ext = ar.reload.extended_cost

      payload = Bids::GridSerializer.call(revision.reload)
      expect(payload[:columns].map { |c| c[:id] }).to include("duration_hours")
      act_row = payload[:rows].find { |r| r[:id] == "activity:#{activity.id}" }
      expect(act_row[:duration_hours]).to eq("4.0000")
      expect(act_row[:editable]).to include("duration_hours")

      result = Bids::BatchPatch.call!(
        bid_revision: revision,
        patches: [ {
          "kind" => "activity", "id" => activity.id,
          "field" => "duration_hours", "value" => "8.0000"
        } ]
      )
      expect(activity.reload.duration_hours).to eq(BigDecimal("8.0000"))
      expect(ar.reload.extended_cost).to eq((before_ext * 2).round(2))
      updated = result[:rows].find { |r| r[:id] == "activity:#{activity.id}" }
      expect(updated[:duration_hours]).to eq("8.0000")
    end
  end

  it "batch-patches use_standby and switches effective equipment rate to standby" do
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
        use_standby: false, rate_source_lineage: "pinned_kit", position: 0
      )
      revision.recalculate!

      result = Bids::BatchPatch.call!(
        bid_revision: revision.reload,
        patches: [ { "kind" => "activity_resource", "id" => ar.id, "field" => "use_standby", "value" => "true" } ]
      )
      expect(ar.reload.use_standby).to eq(true)
      row = result[:rows].find { |r| r[:id] == "activity_resource:#{ar.id}" }
      expect(row[:use_standby]).to eq(true)
      expect(row[:base_rate]).to eq("40.0000")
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
      expect(prompts).to all(include(capture_tags: true))
      expect(prompts.first[:suggested_tags]).to include("wet_soil", "tight_access")
    end
  end

  it "persists rationale_tags from BatchPatch and skips prompt when tags already present" do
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

      tagged = Bids::BatchPatch.call!(
        bid_revision: revision,
        patches: [
          { "kind" => "activity_resource", "id" => ar.id, "field" => "rationale_tags", "value" => "Wet Soil, tight access" }
        ]
      )
      expect(ar.reload.rationale_tags).to eq(%w[wet_soil tight_access])
      expect(tagged[:rows].find { |r| r[:kind] == "activity_resource" }[:rationale_tags]).to eq(%w[wet_soil tight_access])

      prompted = Bids::BatchPatch.call!(
        bid_revision: revision,
        patches: [
          { "kind" => "activity_resource", "id" => ar.id, "field" => "operating_rate", "value" => "80.0000" }
        ]
      )
      expect(prompted[:rationale_prompts]).to eq([])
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

  it "prompts for BidSummary unbalance_rationale when sold_unit_price is >10% off balanced" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "20", description: "Haul", qty: "100.0",
        unit: "CY", item_type: "direct", position: 0
      )
      item.activities.create!(
        tenant: tenant, description: "Haul", qty: "100.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "10.0", position: 0
      ).activity_resources.create!(
        tenant: tenant, resource_code: "TRK-1", resource_class: "equipment",
        qty: "1.0", utilization_factor: "1.0", base_rate: "0.0",
        ownership_rate: "40.0000", operating_rate: "60.0000", standby_rate: "20.0000",
        rate_source_lineage: "pinned_kit", position: 0
      )
      revision.recalculate!
      item.reload
      balanced = item.balanced_unit_price
      expect(balanced).to be_present
      sold = (balanced.to_d * BigDecimal("1.15")).round(4)

      payload = Bids::BatchPatch.call!(
        bid_revision: revision.reload,
        patches: [ { "kind" => "bid_item", "id" => item.id, "field" => "sold_unit_price", "value" => sold.to_s } ]
      )
      prompts = payload[:rationale_prompts]
      expect(prompts.size).to eq(1)
      prompt = prompts.first
      expect(prompt[:kind]).to eq("bid_summary")
      expect(prompt[:field]).to eq("unbalance_rationale")
      expect(prompt[:id]).to eq(revision.bid_summary.id)
      expect(prompt[:message]).to match(/unbalance rationale/i)

      captured = Bids::BatchPatch.call!(
        bid_revision: revision.reload,
        patches: [ {
          "kind" => "bid_summary",
          "id" => revision.bid_summary.id,
          "field" => "unbalance_rationale",
          "value" => "Front-load mobilization"
        } ]
      )
      expect(revision.bid_summary.reload.unbalance_rationale).to include("Front-load")
      expect(captured[:rationale_prompts]).to eq([])
    end
  end

  it "skips unbalance rationale_prompt within 10% or when unbalance_rationale already present" do
    as_tenant(tenant) do
      item = revision.bid_items.create!(
        tenant: tenant, owner_item_no: "21", description: "Fill", qty: "50.0",
        unit: "CY", item_type: "direct", position: 0
      )
      item.activities.create!(
        tenant: tenant, description: "Place", qty: "50.0", unit: "CY",
        calc_mode: "fixed_hours", duration_hours: "5.0", position: 0
      ).activity_resources.create!(
        tenant: tenant, resource_code: "DOZ-1", resource_class: "equipment",
        qty: "1.0", utilization_factor: "1.0", base_rate: "0.0",
        ownership_rate: "50.0000", operating_rate: "40.0000", standby_rate: "20.0000",
        rate_source_lineage: "pinned_kit", position: 0
      )
      revision.recalculate!
      item.reload
      balanced = item.balanced_unit_price
      mild = (balanced.to_d * BigDecimal("1.05")).round(4)
      extreme = (balanced.to_d * BigDecimal("1.20")).round(4)

      mild_payload = Bids::BatchPatch.call!(
        bid_revision: revision.reload,
        patches: [ { "kind" => "bid_item", "id" => item.id, "field" => "sold_unit_price", "value" => mild.to_s } ]
      )
      expect(mild_payload[:rationale_prompts]).to eq([])

      revision.bid_summary.update!(unbalance_rationale: "already noted")
      noted = Bids::BatchPatch.call!(
        bid_revision: revision.reload,
        patches: [ { "kind" => "bid_item", "id" => item.id, "field" => "sold_unit_price", "value" => extreme.to_s } ]
      )
      expect(noted[:rationale_prompts]).to eq([])
    end
  end
end
