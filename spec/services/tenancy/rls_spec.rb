# frozen_string_literal: true

require "rails_helper"

RSpec.describe Tenancy::Rls do
  let(:db) { ApplicationRecord.connection }

  it "restores forced policies on all tenant tables without installing anything in tests" do
    tables = db.tables.select { |table| db.column_exists?(table, :tenant_id) } + [ "tenants" ]
    secured = db.select_values(<<~SQL)
      SELECT c.relname FROM pg_class c JOIN pg_policy p ON p.polrelid = c.oid
      WHERE c.relnamespace = 'public'::regnamespace AND c.relrowsecurity AND c.relforcerowsecurity
        AND p.polname = 'tenant_isolation' AND p.polqual IS NOT NULL AND p.polwithcheck IS NOT NULL
    SQL
    expect(secured).to match_array(tables)
    expect(secured).to include("crew_members", "kit_upgrade_offers", "sessions", "users")
  end

  it "rejects switching tenants in a nested transaction and clears successful and failed scopes" do
    a = create_tenant!
    b = create_tenant!
    current = -> { db.select_value("SELECT public.le_current_tenant()") }
    described_class.with_tenant(a.id) do
      expect(current.call).to eq(a.id)
      expect { described_class.with_tenant(b.id) { raise "unexpected" } }.to raise_error(Tenancy::Rls::IsolationError)
      described_class.with_tenant(a.id) { expect(Current.tenant).to eq(a) }
      expect(current.call).to eq(a.id)
    end
    expect(current.call).to be_nil
    expect { described_class.with_tenant(b.id) { raise "aborted" } }.to raise_error("aborted")
    expect(current.call).to be_nil
    expect(Current.tenant).to be_nil
  end

  it "clears the transaction setting on non-local exit" do
    tenant = create_tenant!
    catch(:halt) { described_class.with_tenant(tenant.id) { throw :halt } }
    expect(db.select_value("SELECT public.le_current_tenant()")).to be_nil
    expect(Current.tenant).to be_nil
  end

  it "refuses to serve requests with the test schema owner as runtime login" do
    # The schema owner is also an unsafe runtime account.
    expect { described_class.verify_runtime!(db) }.to raise_error(Tenancy::Rls::IsolationError)
  end

  it "rejects an audit subject belonging to another company" do
    tenant = create_tenant!
    other = create_tenant!
    expect {
      as_tenant(tenant) { AuditEvent.record!(action: "wrong subject", auditable: other) }
    }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "enforces tenant keys even for a writer with RLS bypass" do
    a = create_tenant!
    b = create_tenant!
    actor = create_user!(tenant: a)
    expect {
      AuditEvent.transaction(requires_new: true) do
        as_tenant(b) { AuditEvent.record!(action: "wrong tenant", user: actor) }
      end
    }.to raise_error(ActiveRecord::InvalidForeignKey, /same_tenant_audit_events_user_id/)
  end
end
