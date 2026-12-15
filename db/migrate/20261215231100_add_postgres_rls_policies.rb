# frozen_string_literal: true

class AddPostgresRlsPolicies < ActiveRecord::Migration[8.1]
  def up
    Tenancy::Rls.install_policies!
  end

  def down
    Tenancy::Rls::TENANT_TABLES.each do |table|
      next unless table_exists?(table)

      execute <<~SQL.squish
        DROP POLICY IF EXISTS tenant_isolation ON #{table};
        ALTER TABLE #{table} NO FORCE ROW LEVEL SECURITY;
        ALTER TABLE #{table} DISABLE ROW LEVEL SECURITY;
      SQL
    end
  end
end
