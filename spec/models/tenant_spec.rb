# frozen_string_literal: true

require "rails_helper"

RSpec.describe Tenant, type: :model do
  it "defaults agent_connector_enabled to false" do
    tenant = create_tenant!
    expect(tenant.agent_connector_enabled).to be(false)
  end

  it "revokes active agent tokens when disabled via kill switch" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    as_tenant(tenant) do
      token, = AgentToken.mint!(name: "bot", scopes: [ "read:kit" ], created_by_user: admin)
      tenant.update!(agent_connector_enabled: true)
      tenant.disable_agent_connector!
      expect(tenant.agent_connector_enabled).to be(false)
      expect(token.reload).to be_revoked
    end
  end
end
