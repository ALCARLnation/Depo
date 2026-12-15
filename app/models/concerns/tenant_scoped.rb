# frozen_string_literal: true

module TenantScoped
  extend ActiveSupport::Concern

  included do
    belongs_to :tenant

    validates :tenant, presence: true

    # Fail closed: no tenant context ⇒ empty relation (never unscoped all-tenants).
    default_scope -> {
      if Current.tenant
        where(tenant_id: Current.tenant.id)
      else
        none
      end
    }

    before_validation :assign_current_tenant, on: :create
  end

  class_methods do
    # Escape hatch for system/seed jobs that must touch another tenant explicitly.
    def unscoped_for_tenant(tenant)
      unscoped.where(tenant_id: tenant.id)
    end
  end

  private

  def assign_current_tenant
    self.tenant ||= Current.tenant
  end
end
