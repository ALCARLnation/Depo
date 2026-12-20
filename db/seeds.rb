# frozen_string_literal: true

return if Rails.env.production?

# Default development tenant + Default Civil Kit (synthetic heavy-civil assemblies).
Tenancy::Rls.with_seed_tenant("demo-civil", "Demo Civil Constructors") do |tenant|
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
end
