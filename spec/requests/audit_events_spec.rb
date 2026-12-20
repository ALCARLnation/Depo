# frozen_string_literal: true

require "rails_helper"

RSpec.describe "AuditEvents", type: :request do
  let(:tenant) { create_tenant! }
  let(:admin) { create_user!(tenant: tenant, role: "admin", name: "Admin") }
  let(:estimator) { create_user!(tenant: tenant, role: "estimator", name: "Est") }

  it "lets admins list and view audit events" do
    event = as_tenant(tenant) do
      AuditEvent.record!(
        action: "bid_revision.json_exported",
        auditable: tenant,
        user: admin,
        payload: { "winning_budget" => true }
      )
    end

    sign_in_as(admin)
    get audit_events_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("bid_revision.json_exported")
    expect(response.body).to include("Audit trail")

    get audit_events_path, params: { action_name: "bid_revision.json_exported" }
    expect(response.body).to include("bid_revision.json_exported")

    get audit_event_path(event)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("winning_budget")
  end

  it "forbids estimators from the audit trail" do
    as_tenant(tenant) do
      AuditEvent.record!(action: "kit_change_proposal.approved", user: admin, auditable: tenant)
    end

    sign_in_as(estimator)
    get audit_events_path
    expect(response).to redirect_to(root_path)
  end
end
