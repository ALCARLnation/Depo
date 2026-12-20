# frozen_string_literal: true

module TenantHelpers
  def create_tenant!(slug: "acme-#{SecureRandom.hex(3)}", name: "Acme Civil")
    Tenant.create!(name: name, slug: slug, agent_connector_enabled: false)
  end

  def create_user!(tenant:, role: "estimator", email: nil, name: "User")
    User.unscoped.create!(
      tenant: tenant,
      name: name,
      email_address: email || "#{role}-#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123",
      role: role
    )
  end

  def as_tenant(tenant)
    actor = Current.session if Current.tenant == tenant
    Current.set(tenant: tenant, session: actor) { yield }
  end

  def sign_in_as(user)
    post session_path, params: {
      tenant_slug: user.tenant.slug,
      email_address: user.email_address,
      password: "password123"
    }
    # Request lifecycle does not guarantee Current remains set between examples' AR reads.
    Current.tenant = user.tenant
    Current.session = user.sessions.order(:id).last
  end
end


RSpec.configure do |config|
  config.include TenantHelpers
  config.before do
    Current.reset
  end
end
