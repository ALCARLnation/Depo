# frozen_string_literal: true

# Active Storage deserializes GlobalIDs before perform callbacks. Bind the
# tenant before deserialization, using the ID captured at enqueue time.
module TenantStorageJob
  def serialize
    super.merge("storage_tenant_id" => @storage_tenant_id || arguments.first.tenant_id)
  end

  def deserialize(data)
    @storage_tenant_id = data.fetch("storage_tenant_id")
    super
  end

  def perform_now
    Tenancy::Rls.with_tenant(@storage_tenant_id || arguments.first.tenant_id) { super }
  end
end

# Attachment callbacks run after the request transaction has ended.
module TenantStorageCallbacks
  private

  def analyze_blob_later
    Tenancy::Rls.with_tenant(tenant_id) { super }
  end

  def purge_dependent_blob
    Tenancy::Rls.with_tenant(tenant_id) { super }
  end
end

Rails.application.config.to_prepare do
  ActiveStorage::BaseJob.prepend(TenantStorageJob)
  ActiveStorage::Attachment.prepend(TenantStorageCallbacks)
  [ ActiveStorage::Blob, ActiveStorage::Attachment, ActiveStorage::VariantRecord ].each do |model|
    model.before_create { self.tenant_id ||= Current.tenant.id }
  end
end
