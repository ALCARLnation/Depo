# frozen_string_literal: true

module Tenancy
  module Rls
    class IsolationError < StandardError; end

    module_function

    def from_slug(slug)
      lookup("tenants", slug.to_s.strip.downcase)
    end

    def from_session(id)
      lookup("sessions", id.to_s) if id.present?
    end

    def from_token(raw)
      lookup("agent_tokens", AgentToken.digest(raw)) if raw.present?
    end

    def lookup(route, value)
      raise IsolationError unless %w[tenants sessions agent_tokens].include?(route)

      ApplicationRecord.uncached do
        ApplicationRecord.connection_pool.with_connection do |db|
          verify_runtime!(db) if Rails.env.production? || ENV["VERIFY_RUNTIME_ROLE"] == "1"
          db.select_value("SELECT le_identity.#{route}(#{db.quote(value)})")
        end
      end
    end
    private_class_method :lookup

    def with_tenant(tenant_id)
      bound_transaction(tenant_id) do |id|
        tenant = Tenant.find(id)
        Current.set(tenant: tenant, session: nil) { yield tenant }
      end
    end

    # Only the offline setup login can allocate and insert the first company.
    def create_personal_company!(name)
      raise IsolationError if from_slug("personal")

      id = Tenant.connection.select_value("SELECT nextval(pg_get_serial_sequence('public.tenants', 'id'))")
      bound_transaction(id) do
        Tenant.create!(id: id, slug: "personal", name: name, agent_connector_enabled: false)
        with_tenant(id) { |tenant| yield tenant }
      end
    end

    def with_seed_tenant(slug, name)
      raise IsolationError unless Rails.env.development? || Rails.env.test?

      existing = from_slug(slug)
      id = existing || Tenant.connection.select_value("SELECT nextval(pg_get_serial_sequence('public.tenants', 'id'))")
      bound_transaction(id) do
        Tenant.create!(id: id, slug: slug, name: name, agent_connector_enabled: false) unless existing
        with_tenant(id) { |tenant| yield tenant }
      end
    end

    # SET LOCAL alone is lost in autocommit and survives RELEASE SAVEPOINT.
    # Pair it with the database transaction ID and clear on successful nested
    # return. PostgreSQL restores settings on exception rollback.
    def bound_transaction(tenant_id)
      id = EstimateInput.id(tenant_id)

      ApplicationRecord.uncached do
        ApplicationRecord.transaction(requires_new: true) do
          db = ApplicationRecord.connection
          verify_runtime!(db) if Rails.env.production? || ENV["VERIFY_RUNTIME_ROLE"] == "1"
          previous = db.select_value("SELECT public.le_current_tenant()")
          if previous && previous != id
            raise IsolationError, "tenant switch inside transaction"
          end

          unless previous
            bind = ActiveRecord::Relation::QueryAttribute.new("tenant", id.to_s, ActiveRecord::Type::String.new)
            db.exec_query(<<~SQL, "Bind tenant", [ bind ])
              SELECT set_config('app.current_tenant_id', $1, true),
                     set_config('app.tenant_xid', pg_current_xact_id()::text, true)
            SQL
          end
          begin
            yield id
          ensure
            # A throw or non-local return can commit a savepoint too.
            db.execute(<<~SQL) unless previous || db.raw_connection.transaction_status == PG::PQTRANS_INERROR
              SELECT set_config('app.current_tenant_id', '', true),
                     set_config('app.tenant_xid', '', true)
            SQL
          end
        end
      end
    end

    private_class_method :bound_transaction

    def verify_runtime!(db)
      safe = db.select_value(<<~SQL)
        SELECT NOT (rolsuper OR rolreplication OR rolbypassrls OR rolcreaterole OR rolcreatedb
          OR has_database_privilege(current_user, current_database(), 'CREATE')
          OR has_schema_privilege(current_user, 'le_identity', 'CREATE')
          OR has_schema_privilege(current_user, 'public', 'CREATE')
          OR EXISTS (SELECT 1 FROM pg_auth_members WHERE member = r.oid)
          OR EXISTS (
            SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE n.nspname = 'public' AND c.relkind = 'r'
              AND (c.relname = 'tenants' OR EXISTS (
                SELECT 1 FROM pg_attribute WHERE attrelid = c.oid AND attname = 'tenant_id' AND NOT attisdropped
              ))
              AND (c.relowner = r.oid OR has_table_privilege(c.oid, 'TRUNCATE,TRIGGER,REFERENCES')
                   OR NOT c.relrowsecurity OR NOT c.relforcerowsecurity
                   OR NOT EXISTS (SELECT 1 FROM pg_policy WHERE polrelid = c.oid AND polname = 'tenant_isolation'
                                  AND polqual IS NOT NULL AND polwithcheck IS NOT NULL AND polcmd = '*')
                   OR EXISTS (SELECT 1 FROM pg_policy WHERE polrelid = c.oid AND polpermissive
                              AND polname <> 'tenant_isolation' AND NOT (polname = 'identity_lookup'
                                AND polcmd = 'r' AND c.relname IN ('tenants','sessions','agent_tokens'))))
          ))
        FROM pg_roles r WHERE rolname = current_user AND current_user = session_user
      SQL
      raise IsolationError, "unsafe runtime role or missing tenant policies" unless safe
    end
  end
end
