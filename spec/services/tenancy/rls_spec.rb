# frozen_string_literal: true

require "rails_helper"

RSpec.describe Tenancy::Rls do
  it "installs tenant_isolation policies and filters for non-superuser roles" do
    tenant_a = create_tenant!(slug: "rls-a-#{SecureRandom.hex(2)}")
    tenant_b = create_tenant!(slug: "rls-b-#{SecureRandom.hex(2)}")

    as_tenant(tenant_a) { Bid.create!(tenant: tenant_a, name: "A Bid", status: "open") }
    as_tenant(tenant_b) { Bid.create!(tenant: tenant_b, name: "B Bid", status: "open") }

    conn = ActiveRecord::Base.connection
    policies = conn.select_values("SELECT tablename FROM pg_policies WHERE policyname = 'tenant_isolation'")
    expect(policies).to include("bids", "estimate_assist_runs")

    described_class.set_tenant!(tenant_a.id)
    expect(conn.select_value("SELECT current_setting('app.current_tenant_id', true)")).to eq(tenant_a.id.to_s)

    # Superusers bypass RLS even with FORCE; assert with a constrained role when creatable.
    begin
      conn.execute("CREATE ROLE le_rls_test NOSUPERUSER NOCREATEDB NOCREATEROLE")
    rescue ActiveRecord::StatementInvalid
      # role may already exist from a prior run
    end
    conn.execute("GRANT USAGE ON SCHEMA public TO le_rls_test")
    conn.execute("GRANT SELECT ON bids TO le_rls_test")

    names = nil
    conn.transaction do
      conn.execute("SET LOCAL ROLE le_rls_test")
      described_class.set_tenant!(tenant_a.id)
      names = conn.select_values("SELECT name FROM bids WHERE name IN ('A Bid', 'B Bid') ORDER BY name")
      raise ActiveRecord::Rollback
    end

    expect(names).to eq([ "A Bid" ])
  ensure
    described_class.clear!
    Current.reset
  end
end
