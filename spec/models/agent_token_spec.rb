# frozen_string_literal: true

require "rails_helper"

RSpec.describe AgentToken, type: :model do
  it "mints digests and authenticates raw tokens" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    as_tenant(tenant) do
      token, raw = AgentToken.mint!(name: "ci", scopes: [ "read:bids", "propose:kit" ], created_by_user: admin)
      expect(token.token_digest).not_to eq(raw)
      expect(AgentToken.authenticate(raw)).to eq(token)
      expect(token.allows?("propose:kit")).to be(true)
      expect(token.allows?("propose:assist")).to be(false)
    end
  end

  it "rejects unknown scopes" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    as_tenant(tenant) do
      expect {
        AgentToken.mint!(name: "bad", scopes: [ "admin:all" ], created_by_user: admin)
      }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end
end
