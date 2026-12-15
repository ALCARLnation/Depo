# frozen_string_literal: true

class CreateKitUpgradeOffers < ActiveRecord::Migration[8.1]
  def change
    create_table :kit_upgrade_offers do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :bid_revision, null: false, foreign_key: true
      t.references :from_kit_revision, null: false, foreign_key: { to_table: :kit_revisions }
      t.references :to_kit_revision, null: false, foreign_key: { to_table: :kit_revisions }
      t.references :offered_by, null: false, foreign_key: { to_table: :users }
      t.references :resolved_by, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "pending"
      t.jsonb :impact_preview, null: false, default: {}
      t.datetime :resolved_at
      t.timestamps
    end

    add_index :kit_upgrade_offers, [ :tenant_id, :bid_revision_id, :status ],
              name: "index_kit_upgrade_offers_on_tenant_revision_status"
  end
end
