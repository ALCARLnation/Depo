class CreateLivingEstimateCore < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_events do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :user, null: true, foreign_key: true
      t.bigint :agent_token_id
      t.string :action, null: false
      t.string :auditable_type
      t.bigint :auditable_id
      t.jsonb :payload, null: false, default: {}

      t.timestamps
    end
    add_index :audit_events, [ :tenant_id, :created_at ]
    add_index :audit_events, [ :auditable_type, :auditable_id ]

    create_table :agent_tokens do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :created_by_user, null: false, foreign_key: { to_table: :users }
      t.string :name, null: false
      t.string :token_digest, null: false
      t.string :token_prefix, null: false
      t.jsonb :scopes, null: false, default: []
      t.datetime :revoked_at
      t.datetime :last_used_at

      t.timestamps
    end
    add_index :agent_tokens, :token_digest, unique: true
    add_index :agent_tokens, [ :tenant_id, :token_prefix ]

    create_table :kit_revisions do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.integer :version, null: false
      t.string :status, null: false, default: "draft"
      t.string :label
      t.jsonb :snapshot, null: false, default: {}
      t.jsonb :ops_log, null: false, default: []
      t.datetime :published_at
      t.references :published_by, null: true, foreign_key: { to_table: :users }

      t.timestamps
    end
    add_index :kit_revisions, [ :tenant_id, :version ], unique: true
    add_index :kit_revisions, [ :tenant_id, :status ]

    create_table :cost_codes do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: false, foreign_key: true, index: true
      t.string :code, null: false
      t.string :description, null: false
      t.string :cost_class, null: false

      t.timestamps
    end
    add_index :cost_codes, [ :kit_revision_id, :code ], unique: true

    create_table :burden_tables do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: false, foreign_key: true, index: true
      t.string :code, null: false
      t.string :description
      t.decimal :payroll_tax_pct, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :workers_comp_pct, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :union_fringe_per_hr, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :ot_multiplier, precision: 18, scale: 4, null: false, default: "1.5"
      t.decimal :dt_multiplier, precision: 18, scale: 4, null: false, default: "2.0"

      t.timestamps
    end
    add_index :burden_tables, [ :kit_revision_id, :code ], unique: true

    create_table :shift_calendars do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: false, foreign_key: true, index: true
      t.string :code, null: false
      t.string :description
      t.decimal :default_shift_hrs, precision: 18, scale: 4, null: false, default: "8.0"
      t.decimal :st_hrs_per_shift, precision: 18, scale: 4, null: false, default: "8.0"
      t.decimal :ot_hrs_per_shift, precision: 18, scale: 4, null: false, default: "0.0"
      t.integer :days_per_week, null: false, default: 5

      t.timestamps
    end
    add_index :shift_calendars, [ :kit_revision_id, :code ], unique: true

    create_table :resources do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: false, foreign_key: true, index: true
      t.references :burden_table, null: true, foreign_key: true
      t.string :code, null: false
      t.string :description, null: false
      t.string :resource_class, null: false
      t.string :unit, null: false, default: "HR"
      t.decimal :base_rate, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :operating_rate, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :ownership_rate, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :standby_rate, precision: 18, scale: 4, null: false, default: "0.0"

      t.timestamps
    end
    add_index :resources, [ :kit_revision_id, :code ], unique: true

    create_table :crews do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: false, foreign_key: true, index: true
      t.references :default_shift_calendar, null: true, foreign_key: { to_table: :shift_calendars }
      t.string :code, null: false
      t.string :description, null: false

      t.timestamps
    end
    add_index :crews, [ :kit_revision_id, :code ], unique: true

    create_table :crew_members do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :crew, null: false, foreign_key: true, index: true
      t.references :resource, null: false, foreign_key: true
      t.decimal :qty, precision: 18, scale: 4, null: false, default: "1.0"
      t.decimal :utilization_factor, precision: 18, scale: 4, null: false, default: "1.0"

      t.timestamps
    end

    create_table :assemblies do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: false, foreign_key: true, index: true
      t.string :code, null: false
      t.string :description, null: false
      t.jsonb :structure, null: false, default: {}

      t.timestamps
    end
    add_index :assemblies, [ :kit_revision_id, :code ], unique: true

    create_table :formula_rules do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: false, foreign_key: true, index: true
      t.string :code, null: false
      t.string :rule_type, null: false
      t.string :description
      t.text :expression, null: false

      t.timestamps
    end
    add_index :formula_rules, [ :kit_revision_id, :code ], unique: true

    create_table :proposal_templates do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: false, foreign_key: true, index: true
      t.string :code, null: false
      t.string :name, null: false
      t.integer :template_version, null: false, default: 1
      t.text :body_html, null: false, default: ""

      t.timestamps
    end
    add_index :proposal_templates, [ :kit_revision_id, :code ], unique: true

    create_table :kit_change_proposals do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :base_kit_revision, null: false, foreign_key: { to_table: :kit_revisions }
      t.references :resulting_kit_revision, null: true, foreign_key: { to_table: :kit_revisions }
      t.string :author_type, null: false, default: "user"
      t.references :author_user, null: true, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "open"
      t.string :title, null: false
      t.text :rationale, null: false
      t.jsonb :evidence_refs, null: false, default: []
      t.jsonb :diff_set, null: false, default: []
      t.datetime :reviewed_at
      t.references :reviewed_by, null: true, foreign_key: { to_table: :users }

      t.timestamps
    end
    add_index :kit_change_proposals, [ :tenant_id, :status ]
  end
end
