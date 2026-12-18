# frozen_string_literal: true

class PasswordResetJob < ApplicationJob
  def perform(tenant_id, user_id)
    Tenancy::Rls.with_tenant(tenant_id) do |tenant|
      PasswordsMailer.reset(tenant.users.find(EstimateInput.id(user_id))).deliver_now
    end
  end
end
