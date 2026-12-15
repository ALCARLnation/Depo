# frozen_string_literal: true

class CreateEstimateAssistRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :estimate_assist_runs do |t|
      t.references :tenant, null: false, foreign_key: true
      t.references :bid_revision, null: false, foreign_key: true
      t.references :requested_by, null: false, foreign_key: { to_table: :users }
      t.string :run_type, null: false
      t.string :status, null: false, default: "pending"
      t.jsonb :input, null: false, default: {}
      t.jsonb :suggestions, null: false, default: []
      t.text :error_message
      t.datetime :started_at
      t.datetime :completed_at
      t.timestamps
    end

    add_index :estimate_assist_runs, [ :tenant_id, :bid_revision_id, :created_at ],
              name: "index_estimate_assist_runs_on_tenant_bid_created"
    add_index :estimate_assist_runs, [ :tenant_id, :status ]
  end
end
