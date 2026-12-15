# frozen_string_literal: true

# Default development tenant + Default Civil Kit (synthetic heavy-civil assemblies).
Current.reset

tenant = Tenant.find_or_create_by!(slug: "demo-civil") do |t|
  t.name = "Demo Civil Constructors"
  t.agent_connector_enabled = false
end

Current.tenant = tenant

owner = User.unscoped.find_or_initialize_by(tenant_id: tenant.id, email_address: "owner@demo.civil")
owner.assign_attributes(name: "Lead Estimator", role: "owner", password: "password123", password_confirmation: "password123")
owner.save!

admin = User.unscoped.find_or_initialize_by(tenant_id: tenant.id, email_address: "admin@demo.civil")
admin.assign_attributes(name: "Estimating Admin", role: "admin", password: "password123", password_confirmation: "password123")
admin.save!

estimator = User.unscoped.find_or_initialize_by(tenant_id: tenant.id, email_address: "estimator@demo.civil")
estimator.assign_attributes(name: "Detail Estimator", role: "estimator", password: "password123", password_confirmation: "password123")
estimator.save!

unless KitRevision.unscoped_for_tenant(tenant).published.exists?
  Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: owner)
end

puts "Seeded tenant=#{tenant.slug} users=owner/admin/estimator kit=v#{KitRevision.unscoped_for_tenant(tenant).published.maximum(:version)}"
