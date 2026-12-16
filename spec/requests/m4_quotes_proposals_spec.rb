# frozen_string_literal: true

require "rails_helper"

RSpec.describe "M4 quotes and proposals", type: :request do
  let(:tenant) { create_tenant! }
  let(:user) { create_user!(tenant: tenant, role: "estimator") }
  let(:admin) { create_user!(tenant: tenant, role: "admin", email: "adm-#{SecureRandom.hex(3)}@example.com") }
  let(:kit) { as_tenant(tenant) { Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: admin) } }
  let(:bid) { as_tenant(tenant) { Bids::Creator.call!(tenant: tenant, name: "M4 Bid", kit_revision: kit) } }
  let(:revision) { as_tenant(tenant) { bid.bid_revisions.first } }

  before { sign_in_as(user) }

  it "creates a quote package and quote with award toggle" do
    post bid_bid_revision_quote_packages_path(bid, revision), params: {
      quote_package: { name: "RCP Supply", scope_description: "18in RCP" }
    }
    package = as_tenant(tenant) { revision.quote_packages.find_by!(name: "RCP Supply") }
    expect(response).to redirect_to(bid_bid_revision_quote_package_path(bid, revision, package))

    post bid_bid_revision_quote_package_quotes_path(bid, revision, package), params: {
      quote: { vendor_name: "PipeCo", amount: "12500.00", status: "received" }
    }
    quote = as_tenant(tenant) { package.quotes.find_by!(vendor_name: "PipeCo") }
    expect(quote.amount).to eq(BigDecimal("12500.00"))

    post award_bid_bid_revision_quote_package_quote_path(bid, revision, package, quote),
         params: { replace_self_perform: true }
    expect(quote.reload.status).to eq("awarded")
    expect(quote.replaces_self_perform).to eq(true)
  end

  it "generates a proposal only for frozen revisions" do
    as_tenant(tenant) do
      revision.bid_items.create!(
        tenant: tenant, owner_item_no: "1", description: "Work", qty: "1.0",
        unit: "LS", item_type: "direct", position: 0
      )
      Bids::Freezer.call!(bid_revision: revision, by: admin)
    end
    template_id = as_tenant(tenant) { kit.proposal_templates.first.id }

    post bid_bid_revision_proposal_artifacts_path(bid, revision), params: {
      proposal_template_id: template_id,
      inclusions: "As specified",
      exclusions: "Unforeseen rock"
    }
    artifact = as_tenant(tenant) { revision.proposal_artifacts.order(:id).last }
    expect(response).to redirect_to(bid_bid_revision_proposal_artifact_path(bid, revision, artifact))
    expect(artifact.pdf).to be_attached
  end

  it "applies workspace command bar patches after preview" do
    post command_workspace_profile_path, params: { command: "Hide standby rate columns" }
    expect(response).to redirect_to(workspace_profile_path)
    post apply_command_workspace_profile_path
    expect(response).to redirect_to(workspace_profile_path)
    profile = as_tenant(tenant) { WorkspaceProfile.find_by!(scope: "user", user_id: user.id) }
    expect(profile.settings["hidden_columns"]).to include("standby_rate")
  end
end
