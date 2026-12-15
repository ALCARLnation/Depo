# frozen_string_literal: true

class CreateBidCalcDomain < ActiveRecord::Migration[8.1]
  def change
    create_table :bids do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.string :name, null: false
      t.string :project_code
      t.string :status, null: false, default: "open"

      t.timestamps
    end
    add_index :bids, [ :tenant_id, :name ]

    create_table :bid_revisions do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :bid, null: false, foreign_key: true, index: true
      t.references :kit_revision, null: true, foreign_key: true
      t.integer :revision_number, null: false, default: 1
      t.string :status, null: false, default: "draft"
      t.decimal :markup_pct, precision: 18, scale: 4, null: false, default: "0.0"
      t.string :spread_method, null: false, default: "pro_rata_cost"
      t.jsonb :burden_snapshot, null: false, default: {}
      t.jsonb :bond_tiers, null: false, default: []
      t.jsonb :shift_calendars, null: false, default: {}
      t.datetime :frozen_at

      t.timestamps
    end
    add_index :bid_revisions, [ :bid_id, :revision_number ], unique: true

    create_table :bid_items do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :bid_revision, null: false, foreign_key: true, index: true
      t.string :owner_item_no, null: false
      t.string :description, null: false
      t.decimal :qty, precision: 18, scale: 4, null: false, default: "0.0"
      t.string :unit, null: false, default: "LS"
      t.string :item_type, null: false, default: "direct"
      t.decimal :lump_amount, precision: 18, scale: 2
      t.decimal :direct_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :spread_allocation, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :balanced_unit_price, precision: 18, scale: 4
      t.decimal :sold_unit_price, precision: 18, scale: 4
      t.integer :position, null: false, default: 0

      t.timestamps
    end
    add_index :bid_items, [ :bid_revision_id, :owner_item_no ]

    create_table :activities do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :bid_item, null: false, foreign_key: true, index: true
      t.string :key
      t.string :description, null: false
      t.decimal :qty, precision: 18, scale: 4, null: false, default: "0.0"
      t.string :unit, null: false, default: "EA"
      t.string :calc_mode, null: false, default: "production"
      t.decimal :production_rate, precision: 18, scale: 4
      t.string :production_unit
      t.decimal :fleet_qty, precision: 18, scale: 4
      t.string :shift_calendar_key
      t.decimal :duration_hours, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :st_hours, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :ot_hours, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :labor_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :equipment_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :material_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :direct_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :spread_allocation, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :materials_lump, precision: 18, scale: 2
      t.bigint :assembled_from_id
      t.text :rationale_note
      t.jsonb :rationale_tags, null: false, default: []
      t.integer :position, null: false, default: 0

      t.timestamps
    end
    add_index :activities, [ :bid_item_id, :key ]

    create_table :activity_resources do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :activity, null: false, foreign_key: true, index: true
      t.references :resource, null: true, foreign_key: true
      t.string :resource_code, null: false
      t.string :resource_class, null: false
      t.decimal :qty, precision: 18, scale: 4, null: false, default: "1.0"
      t.decimal :utilization_factor, precision: 18, scale: 4, null: false, default: "1.0"
      t.decimal :waste_pct, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :qty_per_unit, precision: 18, scale: 4
      t.decimal :base_rate, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :ownership_rate, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :operating_rate, precision: 18, scale: 4, null: false, default: "0.0"
      t.decimal :standby_rate, precision: 18, scale: 4, null: false, default: "0.0"
      t.boolean :use_standby, null: false, default: false
      t.string :rate_source_lineage, null: false, default: "bid_override"
      t.decimal :extended_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.text :rationale_note
      t.jsonb :rationale_tags, null: false, default: []
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    create_table :spread_allocations do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :bid_revision, null: false, foreign_key: true, index: true
      t.references :source_bid_item, null: false, foreign_key: { to_table: :bid_items }
      t.string :method, null: false, default: "pro_rata_cost"
      t.decimal :amount, precision: 18, scale: 2, null: false, default: "0.0"

      t.timestamps
    end

    create_table :bid_summaries do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :bid_revision, null: false, foreign_key: true, index: { unique: true }
      t.decimal :direct_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :indirect_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :markup_total, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :bond_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :tax_cost, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :unbalanced_adjustments, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :subtotal_pre_bond, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :total_bid_price, precision: 18, scale: 2, null: false, default: "0.0"
      t.decimal :margin_pct, precision: 18, scale: 4
      t.text :strategy_notes
      t.text :unbalance_rationale

      t.timestamps
    end

    # Minimal Quote table for decision_reason schema lock (full QuotePackage UX in M4).
    create_table :quotes do |t|
      t.references :tenant, null: false, foreign_key: true, index: true
      t.references :bid_revision, null: false, foreign_key: true, index: true
      t.string :vendor_name, null: false
      t.decimal :amount, precision: 18, scale: 2, null: false, default: "0.0"
      t.string :status, null: false, default: "received"
      t.boolean :replaces_self_perform, null: false, default: false
      t.text :decision_reason
      t.jsonb :scope_links, null: false, default: []

      t.timestamps
    end
  end
end
