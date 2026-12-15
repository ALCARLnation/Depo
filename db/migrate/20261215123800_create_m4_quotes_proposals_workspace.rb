# frozen_string_literal: true

class CreateM4QuotesProposalsWorkspace < ActiveRecord::Migration[8.1]
  def change
    create_table :quote_packages do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :bid_revision, null: false, foreign_key: true
      t.string :name, null: false
      t.string :scope_description
      t.datetime :due_at
      t.timestamps
    end
    add_index :quote_packages, [ :bid_revision_id, :name ]

    add_reference :quotes, :quote_package, foreign_key: true
    add_column :quotes, :notes, :text

    create_table :proposal_artifacts do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :bid_revision, null: false, foreign_key: true
      t.references :proposal_template, null: false, foreign_key: true
      t.integer :template_version, null: false
      t.text :rendered_html, null: false
      t.jsonb :data_snapshot, null: false, default: {}
      t.datetime :generated_at, null: false
      t.timestamps
    end

    create_table :workspace_profiles do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :scope, null: false # company | division | user
      t.string :division_key
      t.references :user, foreign_key: true
      t.jsonb :settings, null: false, default: {}
      t.timestamps
    end
    add_index :workspace_profiles, [ :tenant_id, :scope, :division_key, :user_id ],
              unique: true, name: "index_workspace_profiles_unique_scope"
  end
end
