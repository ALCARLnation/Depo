# frozen_string_literal: true

class AuditEvent < ApplicationRecord
  include TenantScoped

  belongs_to :user, optional: true
  belongs_to :agent_token, optional: true
  belongs_to :auditable, polymorphic: true, optional: true

  validates :action, presence: true

  def self.record!(action:, auditable: nil, payload: {}, user: Current.user, agent_token: nil)
    create!(
      action: action,
      auditable: auditable,
      payload: payload,
      user: user,
      agent_token: agent_token,
      tenant: Current.tenant || user&.tenant || auditable.try(:tenant)
    )
  end
end
