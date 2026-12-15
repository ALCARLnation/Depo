# frozen_string_literal: true

require "rails_helper"

RSpec.describe Kits::DiffSet::Applier do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin") }
  let!(:kit) do
    as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) }
  end

  it "approves a proposal, publishes a new kit version, and updates resource rates" do
    as_tenant(tenant) do
      resource = kit.resources.find_by!(code: "EX-336")
      proposal = KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: kit,
        author_type: "user",
        author_user: admin,
        title: "Q3 excavator rate update",
        rationale: "AI scan of Q3 equipment invoices",
        evidence_refs: [ { "source" => "q3-invoices" } ],
        diff_set: [
          {
            "op" => "update_resource_rate",
            "code" => "EX-336",
            "operating_rate" => "192.5000",
            "before_operating_rate" => resource.operating_rate.to_s("F")
          }
        ]
      )

      expect(proposal.preview_rows.first).to include("EX-336")
      new_kit = proposal.approve!(by: admin)

      expect(proposal.reload.status).to eq("approved")
      expect(new_kit.version).to eq(kit.version + 1)
      expect(new_kit).to be_published
      expect(new_kit.resources.find_by!(code: "EX-336").operating_rate).to eq(BigDecimal("192.5000"))
      expect(kit.resources.find_by!(code: "EX-336").operating_rate).to eq(resource.operating_rate)
      expect(AuditEvent.where(action: "kit_change_proposal.approved").count).to eq(1)
    end
  end

  it "reverts an approved proposal with inverse ops" do
    as_tenant(tenant) do
      resource = kit.resources.find_by!(code: "EX-336")
      before = resource.operating_rate
      proposal = KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: kit,
        author_type: "ai_agent",
        title: "Bump excavator",
        rationale: "Vendor sheet",
        diff_set: [
          {
            "op" => "update_resource_rate",
            "code" => "EX-336",
            "operating_rate" => "200.0000",
            "before_operating_rate" => before.to_s("F")
          }
        ]
      )
      proposal.approve!(by: admin)
      reverted = proposal.revert!(by: admin)

      expect(proposal.reload.status).to eq("reverted")
      expect(reverted.resources.find_by!(code: "EX-336").operating_rate).to eq(before)
    end
  end

  it "requires rationale on proposals" do
    as_tenant(tenant) do
      proposal = KitChangeProposal.new(
        tenant: tenant,
        base_kit_revision: kit,
        title: "No why",
        rationale: "",
        diff_set: [ { "op" => "upsert_cost_code", "code" => "999", "description" => "X", "cost_class" => "other" } ]
      )
      expect(proposal).not_to be_valid
      expect(proposal.errors[:rationale]).to be_present
    end
  end
end
