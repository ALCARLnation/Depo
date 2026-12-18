# frozen_string_literal: true

class AuditEvent < ApplicationRecord
  include TenantScoped

  belongs_to :user, optional: true
  belongs_to :agent_token, optional: true
  belongs_to :auditable, polymorphic: true, optional: true

  validates :action, presence: true

  validate on: :create do
    if auditable_id || auditable_type
      owner = auditable.is_a?(Tenant) ? auditable.id : auditable&.tenant_id
      errors.add(:auditable, "must belong to this company") unless owner && owner == tenant_id
    end
  end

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
