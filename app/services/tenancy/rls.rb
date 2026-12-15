# frozen_string_literal: true

module Tenancy
  # Sets Postgres session GUC used by FORCE ROW LEVEL SECURITY policies.
  module Rls
    TENANT_TABLES = %w[
      users
      agent_tokens
      audit_events
      kit_revisions
      cost_codes
      resources
      burden_tables
      shift_calendars
      crews
      assemblies
      formula_rules
      proposal_templates
      kit_change_proposals
      bids
      bid_revisions
      bid_items
      activities
      activity_resources
      spread_allocations
      bid_summaries
      quotes
      quote_packages
      proposal_artifacts
      workspace_profiles
      estimate_assist_runs
      kit_upgrade_offers
    ].freeze

    module_function

    def set_tenant!(tenant_id)
      id = tenant_id.to_i
      raise ArgumentError, "tenant_id required" if id <= 0

      connection.execute(
        ActiveRecord::Base.sanitize_sql_array(
          [ "SELECT set_config('app.current_tenant_id', ?, true)", id.to_s ]
        )
      )
    end

    def clear!
      connection.execute("SELECT set_config('app.current_tenant_id', '', true)")
    end

    def install_policies!
      TENANT_TABLES.each do |table|
        next unless connection.table_exists?(table)
        next unless connection.column_exists?(table, :tenant_id)

        connection.execute(<<~SQL.squish)
          ALTER TABLE #{table} ENABLE ROW LEVEL SECURITY;
          ALTER TABLE #{table} FORCE ROW LEVEL SECURITY;
          DROP POLICY IF EXISTS tenant_isolation ON #{table};
          CREATE POLICY tenant_isolation ON #{table}
            USING (
              current_setting('app.current_tenant_id', true) IS NULL
              OR current_setting('app.current_tenant_id', true) = ''
              OR tenant_id = NULLIF(current_setting('app.current_tenant_id', true), '')::bigint
            )
            WITH CHECK (
              current_setting('app.current_tenant_id', true) IS NULL
              OR current_setting('app.current_tenant_id', true) = ''
              OR tenant_id = NULLIF(current_setting('app.current_tenant_id', true), '')::bigint
            );
        SQL
      end
    end

    def connection
      ActiveRecord::Base.connection
    end
  end
end
