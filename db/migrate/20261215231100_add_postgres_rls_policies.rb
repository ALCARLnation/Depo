# frozen_string_literal: true

# Keep historical replay independent of application code and fail closed even
# when upgrading in stages. The M6.3 migration replaces these initial policies.
class AddPostgresRlsPolicies < ActiveRecord::Migration[8.1]
  def up
    connection.tables.each do |name|
      next unless column_exists?(name, :tenant_id)

      table = connection.quote_table_name(name)
      execute <<~SQL
        ALTER TABLE #{table} ENABLE ROW LEVEL SECURITY;
        ALTER TABLE #{table} FORCE ROW LEVEL SECURITY;
        CREATE POLICY tenant_isolation ON #{table}
          USING (tenant_id::text = current_setting('app.current_tenant_id', true))
          WITH CHECK (tenant_id::text = current_setting('app.current_tenant_id', true));
      SQL
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Do not disable tenant isolation"
  end
end
