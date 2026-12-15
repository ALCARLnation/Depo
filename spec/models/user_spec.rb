# frozen_string_literal: true

require "rails_helper"

RSpec.describe User, type: :model do
  it "enforces RBAC role vocabulary" do
    tenant = create_tenant!
    user = build_user(tenant)
    user.role = "superuser"
    expect(user).not_to be_valid
  end

  def build_user(tenant)
    User.new(
      tenant: tenant,
      name: "X",
      email_address: "x@example.com",
      password: "password123",
      role: "estimator"
    )
  end
end
