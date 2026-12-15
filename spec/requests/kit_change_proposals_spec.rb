# frozen_string_literal: true

require "rails_helper"

RSpec.describe "KitChangeProposals", type: :request do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin", name: "Admin") }
  let(:estimator) { create_user!(tenant: tenant, role: "estimator", name: "Estimator") }
  let!(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }

  it "lets an estimator open a proposal and an admin approve it" do
    before_rate = as_tenant(tenant) { kit.resources.find_by!(code: "RCP-18").base_rate.to_s("F") }
    sign_in_as(estimator)
    post kit_change_proposals_path, params: {
      kit_change_proposal: {
        base_kit_revision_id: kit.id,
        title: "Pipe price bump",
        rationale: "Supplier quote Q-22",
        evidence_refs_json: '[{"quote_id":"Q-22"}]',
        diff_set_json: [
          {
            op: "update_resource_rate",
            code: "RCP-18",
            base_rate: "72.0000",
            before_base_rate: before_rate
          }
        ].to_json
      }
    }
    proposal = as_tenant(tenant) { KitChangeProposal.order(:id).last }
    expect(response).to redirect_to(kit_change_proposal_path(proposal))
    expect(proposal.rationale).to eq("Supplier quote Q-22")
    expect(proposal.status).to eq("open")

    delete session_path
    sign_in_as(admin)
    post approve_kit_change_proposal_path(proposal)
    expect(response).to redirect_to(kit_change_proposal_path(proposal))
    as_tenant(tenant) do
      expect(proposal.reload.status).to eq("approved")
      expect(proposal.resulting_kit_revision.resources.find_by!(code: "RCP-18").base_rate).to eq(BigDecimal("72.0000"))
    end
  end


  it "forbids estimators from approving" do
    proposal = as_tenant(tenant) do
      KitChangeProposal.create!(
        tenant: tenant,
        base_kit_revision: kit,
        author_type: "user",
        author_user: estimator,
        title: "x",
        rationale: "because",
        diff_set: [ { "op" => "upsert_cost_code", "code" => "701", "description" => "Fence", "cost_class" => "other" } ]
      )
    end

    sign_in_as(estimator)
    post approve_kit_change_proposal_path(proposal)
    expect(response).to redirect_to(root_path)
    expect(proposal.reload.status).to eq("open")
  end
end
