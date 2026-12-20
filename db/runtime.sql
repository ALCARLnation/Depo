-- Apply as the schema owner to a dedicated database after migration or restore.
-- psql -X -v runtime_role=depo_runtime -f db/runtime.sql
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = pg_catalog, public;
SELECT set_config('app.runtime_role', :'runtime_role', true);
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT FROM pg_roles r WHERE rolname = current_setting('app.runtime_role')
      AND rolcanlogin AND NOT (rolsuper OR rolbypassrls OR rolreplication OR rolcreaterole OR rolcreatedb)
      AND NOT EXISTS (SELECT FROM pg_auth_members WHERE member = r.oid)
      AND NOT EXISTS (SELECT FROM pg_class WHERE relowner = r.oid)
      AND NOT has_database_privilege(r.oid, current_database(), 'CREATE')
  ) THEN
    RAISE EXCEPTION 'Expected a dedicated unprivileged runtime login';
  END IF;
END $$;

REVOKE CREATE ON SCHEMA public FROM PUBLIC, :"runtime_role";
REVOKE ALL ON SCHEMA le_identity FROM PUBLIC, :"runtime_role";
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA le_identity FROM PUBLIC, :"runtime_role";
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM :"runtime_role";
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM :"runtime_role";
GRANT USAGE ON SCHEMA public, le_identity TO :"runtime_role";
GRANT EXECUTE ON FUNCTION le_identity.tenants(text), le_identity.sessions(text),
  le_identity.agent_tokens(text), public.le_current_tenant() TO :"runtime_role";

GRANT SELECT, UPDATE (agent_connector_enabled, updated_at) ON tenants TO :"runtime_role";
GRANT SELECT, UPDATE (password_digest, otp_secret, otp_enabled_at, updated_at) ON users TO :"runtime_role";
GRANT SELECT, INSERT, DELETE ON sessions TO :"runtime_role";
GRANT SELECT, INSERT, UPDATE (revoked_at, last_used_at, updated_at) ON agent_tokens TO :"runtime_role";
GRANT SELECT, INSERT ON audit_events, proposal_artifacts TO :"runtime_role";
-- Active Storage touches its parent after attaching the PDF.
GRANT UPDATE (updated_at) ON proposal_artifacts TO :"runtime_role";
GRANT SELECT, INSERT, UPDATE ON bids, bid_revisions, kit_change_proposals, kit_upgrade_offers,
  estimate_assist_runs, workspace_profiles, quotes, quote_packages, bid_summaries,
  kit_revisions, assemblies, burden_tables, cost_codes, crews, formula_rules,
  proposal_templates, resources, shift_calendars TO :"runtime_role";
GRANT SELECT, INSERT, UPDATE, DELETE ON bid_items, activities, activity_resources,
  spread_allocations, crew_members,
  active_storage_blobs, active_storage_attachments, active_storage_variant_records TO :"runtime_role";

-- No default grants on future tables or sequences.
SELECT format('GRANT USAGE ON SEQUENCE %s TO %I', pg_get_serial_sequence(oid::regclass::text, 'id'), :'runtime_role')
FROM pg_class WHERE relnamespace = 'public'::regnamespace AND relkind = 'r'
  AND has_table_privilege(:'runtime_role', oid, 'INSERT') AND relrowsecurity
\gexec
COMMIT;
