class CreateTenants < ActiveRecord::Migration[8.1]
  def change
    create_table :tenants do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.boolean :agent_connector_enabled, null: false, default: false

      t.timestamps
    end
    add_index :tenants, :slug, unique: true
  end
end
