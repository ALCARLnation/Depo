# frozen_string_literal: true

class HardenTenantBoundary < ActiveRecord::Migration[8.1]
  # No general-purpose privileged reader. Each function returns one routing ID
  # from an exact match. Authentication still runs inside the resulting scope.
  ROUTES = {
    "tenants" => [ "slug", "id" ],
    "sessions" => [ "id", "tenant_id" ],
    "agent_tokens" => [ "token_digest", "tenant_id" ]
  }.freeze

  def up
    execute "CREATE SCHEMA le_identity"
    execute "REVOKE ALL ON SCHEMA le_identity FROM PUBLIC"
    add_column :sessions, :tenant_id, :bigint
    storage = %i[active_storage_attachments active_storage_blobs active_storage_variant_records]
    storage.each { |table| add_column table, :tenant_id, :bigint }
    # Existing FORCE policies also apply when a non-superuser owns the tables.
    select_values("SELECT id FROM public.tenants").each do |id|
      execute "SELECT set_config('app.current_tenant_id', '#{Integer(id)}', true)"
      execute <<~SQL
        UPDATE public.sessions s SET tenant_id = u.tenant_id FROM public.users u
        WHERE s.user_id = u.id AND u.tenant_id = #{Integer(id)}
      SQL
      { "Quote" => "quotes", "ProposalArtifact" => "proposal_artifacts" }.each do |type, table|
        execute <<~SQL
          UPDATE public.active_storage_attachments a SET tenant_id = p.tenant_id
          FROM public.#{table} p WHERE a.record_type = '#{type}' AND a.record_id = p.id
            AND p.tenant_id = #{Integer(id)}
        SQL
      end
    end
    execute "SELECT set_config('app.current_tenant_id', '', true)"
    change_column_null :sessions, :tenant_id, false
    add_foreign_key :sessions, :tenants

    # Refuse unknown, orphaned or shared files. Never guess ownership or
    # discard data. Composite keys also verify both polymorphic parent types.
    execute <<~SQL
      UPDATE public.active_storage_blobs b SET tenant_id = a.tenant_id
        FROM public.active_storage_attachments a WHERE a.blob_id = b.id;
      UPDATE public.active_storage_variant_records v SET tenant_id = b.tenant_id
        FROM public.active_storage_blobs b WHERE v.blob_id = b.id;
      ALTER TABLE public.active_storage_attachments
        ADD CONSTRAINT supported_attachment CHECK (record_type IN ('Quote', 'ProposalArtifact')),
        ADD COLUMN quote_id bigint GENERATED ALWAYS AS
          (CASE WHEN record_type = 'Quote' THEN record_id END) STORED,
        ADD COLUMN artifact_id bigint GENERATED ALWAYS AS
          (CASE WHEN record_type = 'ProposalArtifact' THEN record_id END) STORED;
    SQL
    storage.each do |table|
      change_column_null table, :tenant_id, false
      add_foreign_key table, :tenants
    end

    # PostgreSQL referential checks bypass row policies. Keep the original
    # single-column FKs for Rails associations and add validated pairs.
    tables = connection.tables.select { |name| column_exists?(name, :tenant_id) }
    tables.each do |table|
      add_index table, %i[tenant_id id], unique: true, name: "tenant_key_#{table}"
    end
    tables.each do |table|
      connection.foreign_keys(table).each do |fk|
        next unless tables.include?(fk.to_table)

        pair(table, fk.column, fk.to_table)
      end
    end
    pair("active_storage_attachments", "quote_id", "quotes")
    pair("active_storage_attachments", "artifact_id", "proposal_artifacts")
    pair("activities", "assembled_from_id", "assemblies")
    pair("audit_events", "agent_token_id", "agent_tokens")

    execute <<~SQL
      CREATE FUNCTION public.le_current_tenant() RETURNS bigint
        LANGUAGE sql STABLE SET search_path = pg_catalog AS $fn$
        SELECT CASE
          WHEN current_setting('app.tenant_xid', true) = pg_current_xact_id_if_assigned()::text
           AND current_setting('app.current_tenant_id', true) ~ '^[1-9][0-9]{0,18}$'
          THEN current_setting('app.current_tenant_id', true)::bigint
        END
      $fn$
    SQL
    (tables + [ "tenants" ]).each do |name|
      table = connection.quote_table_name(name)
      key = name == "tenants" ? "id" : "tenant_id"
      execute <<~SQL
        ALTER TABLE #{table} ENABLE ROW LEVEL SECURITY;
        ALTER TABLE #{table} FORCE ROW LEVEL SECURITY;
        DROP POLICY IF EXISTS tenant_isolation ON #{table};
        CREATE POLICY tenant_isolation ON #{table}
          USING (#{key} = (SELECT public.le_current_tenant()))
          WITH CHECK (#{key} = (SELECT public.le_current_tenant()));
      SQL
    end
    ROUTES.each { |table, (key, result)| install_route(table, key, result) }
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Do not restore permissive tenant policies"
  end

  private

  def pair(table, column, parent)
    add_foreign_key table, parent, column: [ :tenant_id, column ], primary_key: %i[tenant_id id],
      name: "same_tenant_#{table}_#{column}"
  end

  def install_route(table, key, result)
    # Only the function owner can use this policy. Restore the selector
    # on return, including on exceptions. No caller-supplied SQL or search path.
    execute <<~SQL
      CREATE POLICY identity_lookup ON public.#{table} FOR SELECT USING (
        current_user = pg_catalog.pg_get_userbyid(
          (SELECT relowner FROM pg_catalog.pg_class WHERE oid = 'public.#{table}'::regclass)
        ) AND #{key}::text = current_setting('app.lookup_key', true)
      );
      CREATE FUNCTION le_identity.#{table}(lookup text) RETURNS bigint
        LANGUAGE plpgsql SECURITY DEFINER STRICT
        SET search_path = pg_catalog AS $fn$
      DECLARE
        previous text := current_setting('app.lookup_key', true);
        tenant bigint;
      BEGIN
        PERFORM set_config('app.lookup_key', lookup, true);
        tenant := (SELECT #{result} FROM public.#{table} WHERE #{key} = lookup::#{key == "id" ? "bigint" : "text"});
        PERFORM set_config('app.lookup_key', coalesce(previous, ''), true);
        RETURN tenant;
      END
      $fn$;
      REVOKE ALL ON FUNCTION le_identity.#{table}(text) FROM PUBLIC;
    SQL
  end
end
