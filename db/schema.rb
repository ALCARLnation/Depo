# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_17_230000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "activities", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_item_id", null: false
    t.string "key"
    t.string "description", null: false
    t.decimal "qty", precision: 18, scale: 4, default: "0.0", null: false
    t.string "unit", default: "EA", null: false
    t.string "calc_mode", default: "production", null: false
    t.decimal "production_rate", precision: 18, scale: 4
    t.string "production_unit"
    t.decimal "fleet_qty", precision: 18, scale: 4
    t.string "shift_calendar_key"
    t.decimal "duration_hours", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "st_hours", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "ot_hours", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "labor_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "equipment_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "material_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "direct_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "spread_allocation", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "materials_lump", precision: 18, scale: 2
    t.bigint "assembled_from_id"
    t.text "rationale_note"
    t.jsonb "rationale_tags", default: [], null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bid_item_id", "key"], name: "index_activities_on_bid_item_id_and_key"
    t.index ["bid_item_id"], name: "index_activities_on_bid_item_id"
    t.index ["tenant_id"], name: "index_activities_on_tenant_id"
  end

  create_table "activity_resources", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "activity_id", null: false
    t.bigint "resource_id"
    t.string "resource_code", null: false
    t.string "resource_class", null: false
    t.decimal "qty", precision: 18, scale: 4, default: "1.0", null: false
    t.decimal "utilization_factor", precision: 18, scale: 4, default: "1.0", null: false
    t.decimal "waste_pct", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "qty_per_unit", precision: 18, scale: 4
    t.decimal "base_rate", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "ownership_rate", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "operating_rate", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "standby_rate", precision: 18, scale: 4, default: "0.0", null: false
    t.boolean "use_standby", default: false, null: false
    t.string "rate_source_lineage", default: "bid_override", null: false
    t.decimal "extended_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.text "rationale_note"
    t.jsonb "rationale_tags", default: [], null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["activity_id"], name: "index_activity_resources_on_activity_id"
    t.index ["resource_id"], name: "index_activity_resources_on_resource_id"
    t.index ["tenant_id"], name: "index_activity_resources_on_tenant_id"
  end

  create_table "agent_tokens", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "created_by_user_id", null: false
    t.string "name", null: false
    t.string "token_digest", null: false
    t.string "token_prefix", null: false
    t.jsonb "scopes", default: [], null: false
    t.datetime "revoked_at"
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_user_id"], name: "index_agent_tokens_on_created_by_user_id"
    t.index ["tenant_id", "token_prefix"], name: "index_agent_tokens_on_tenant_id_and_token_prefix"
    t.index ["tenant_id"], name: "index_agent_tokens_on_tenant_id"
    t.index ["token_digest"], name: "index_agent_tokens_on_token_digest", unique: true
  end

  create_table "assemblies", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "kit_revision_id", null: false
    t.string "code", null: false
    t.string "description", null: false
    t.jsonb "structure", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kit_revision_id", "code"], name: "index_assemblies_on_kit_revision_id_and_code", unique: true
    t.index ["kit_revision_id"], name: "index_assemblies_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_assemblies_on_tenant_id"
  end

  create_table "audit_events", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "user_id"
    t.bigint "agent_token_id"
    t.string "action", null: false
    t.string "auditable_type"
    t.bigint "auditable_id"
    t.jsonb "payload", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["auditable_type", "auditable_id"], name: "index_audit_events_on_auditable_type_and_auditable_id"
    t.index ["tenant_id", "created_at"], name: "index_audit_events_on_tenant_id_and_created_at"
    t.index ["tenant_id"], name: "index_audit_events_on_tenant_id"
    t.index ["user_id"], name: "index_audit_events_on_user_id"
  end

  create_table "bid_items", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_revision_id", null: false
    t.string "owner_item_no", null: false
    t.string "description", null: false
    t.decimal "qty", precision: 18, scale: 4, default: "0.0", null: false
    t.string "unit", default: "LS", null: false
    t.string "item_type", default: "direct", null: false
    t.decimal "lump_amount", precision: 18, scale: 2
    t.decimal "direct_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "spread_allocation", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "balanced_unit_price", precision: 18, scale: 4
    t.decimal "sold_unit_price", precision: 18, scale: 4
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bid_revision_id", "owner_item_no"], name: "index_bid_items_on_bid_revision_id_and_owner_item_no"
    t.index ["bid_revision_id"], name: "index_bid_items_on_bid_revision_id"
    t.index ["tenant_id"], name: "index_bid_items_on_tenant_id"
  end

  create_table "bid_revisions", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_id", null: false
    t.bigint "kit_revision_id"
    t.integer "revision_number", default: 1, null: false
    t.string "status", default: "draft", null: false
    t.decimal "markup_pct", precision: 18, scale: 4, default: "0.0", null: false
    t.string "spread_method", default: "pro_rata_cost", null: false
    t.jsonb "burden_snapshot", default: {}, null: false
    t.jsonb "bond_tiers", default: [], null: false
    t.jsonb "shift_calendars", default: {}, null: false
    t.datetime "frozen_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "profit_pct", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "tax_pct", precision: 18, scale: 4, default: "0.0", null: false
    t.index ["bid_id", "revision_number"], name: "index_bid_revisions_on_bid_id_and_revision_number", unique: true
    t.index ["bid_id"], name: "index_bid_revisions_on_bid_id"
    t.index ["kit_revision_id"], name: "index_bid_revisions_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_bid_revisions_on_tenant_id"
  end

  create_table "bid_summaries", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_revision_id", null: false
    t.decimal "direct_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "indirect_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "markup_total", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "bond_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "tax_cost", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "unbalanced_adjustments", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "subtotal_pre_bond", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "total_bid_price", precision: 18, scale: 2, default: "0.0", null: false
    t.decimal "margin_pct", precision: 18, scale: 4
    t.text "strategy_notes"
    t.text "unbalance_rationale"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "proposal_inclusions"
    t.text "proposal_exclusions"
    t.text "proposal_clarifications"
    t.decimal "profit_total", precision: 18, scale: 2, default: "0.0", null: false
    t.index ["bid_revision_id"], name: "index_bid_summaries_on_bid_revision_id", unique: true
    t.index ["tenant_id"], name: "index_bid_summaries_on_tenant_id"
  end

  create_table "bids", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.string "name", null: false
    t.string "project_code"
    t.string "status", default: "open", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "name"], name: "index_bids_on_tenant_id_and_name"
    t.index ["tenant_id"], name: "index_bids_on_tenant_id"
  end

  create_table "burden_tables", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "kit_revision_id", null: false
    t.string "code", null: false
    t.string "description"
    t.decimal "payroll_tax_pct", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "workers_comp_pct", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "union_fringe_per_hr", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "ot_multiplier", precision: 18, scale: 4, default: "1.5", null: false
    t.decimal "dt_multiplier", precision: 18, scale: 4, default: "2.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kit_revision_id", "code"], name: "index_burden_tables_on_kit_revision_id_and_code", unique: true
    t.index ["kit_revision_id"], name: "index_burden_tables_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_burden_tables_on_tenant_id"
  end

  create_table "cost_codes", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "kit_revision_id", null: false
    t.string "code", null: false
    t.string "description", null: false
    t.string "cost_class", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kit_revision_id", "code"], name: "index_cost_codes_on_kit_revision_id_and_code", unique: true
    t.index ["kit_revision_id"], name: "index_cost_codes_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_cost_codes_on_tenant_id"
  end

  create_table "crew_members", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "crew_id", null: false
    t.bigint "resource_id", null: false
    t.decimal "qty", precision: 18, scale: 4, default: "1.0", null: false
    t.decimal "utilization_factor", precision: 18, scale: 4, default: "1.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["crew_id"], name: "index_crew_members_on_crew_id"
    t.index ["resource_id"], name: "index_crew_members_on_resource_id"
    t.index ["tenant_id"], name: "index_crew_members_on_tenant_id"
  end

  create_table "crews", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "kit_revision_id", null: false
    t.bigint "default_shift_calendar_id"
    t.string "code", null: false
    t.string "description", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["default_shift_calendar_id"], name: "index_crews_on_default_shift_calendar_id"
    t.index ["kit_revision_id", "code"], name: "index_crews_on_kit_revision_id_and_code", unique: true
    t.index ["kit_revision_id"], name: "index_crews_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_crews_on_tenant_id"
  end

  create_table "estimate_assist_runs", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_revision_id", null: false
    t.bigint "requested_by_id", null: false
    t.string "run_type", null: false
    t.string "status", default: "pending", null: false
    t.jsonb "input", default: {}, null: false
    t.jsonb "suggestions", default: [], null: false
    t.text "error_message"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bid_revision_id"], name: "index_estimate_assist_runs_on_bid_revision_id"
    t.index ["requested_by_id"], name: "index_estimate_assist_runs_on_requested_by_id"
    t.index ["tenant_id", "bid_revision_id", "created_at"], name: "index_estimate_assist_runs_on_tenant_bid_created"
    t.index ["tenant_id", "status"], name: "index_estimate_assist_runs_on_tenant_id_and_status"
    t.index ["tenant_id"], name: "index_estimate_assist_runs_on_tenant_id"
  end

  create_table "formula_rules", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "kit_revision_id", null: false
    t.string "code", null: false
    t.string "rule_type", null: false
    t.string "description"
    t.text "expression", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kit_revision_id", "code"], name: "index_formula_rules_on_kit_revision_id_and_code", unique: true
    t.index ["kit_revision_id"], name: "index_formula_rules_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_formula_rules_on_tenant_id"
  end

  create_table "kit_change_proposals", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "base_kit_revision_id", null: false
    t.bigint "resulting_kit_revision_id"
    t.string "author_type", default: "user", null: false
    t.bigint "author_user_id"
    t.string "status", default: "open", null: false
    t.string "title", null: false
    t.text "rationale", null: false
    t.jsonb "evidence_refs", default: [], null: false
    t.jsonb "diff_set", default: [], null: false
    t.datetime "reviewed_at"
    t.bigint "reviewed_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_user_id"], name: "index_kit_change_proposals_on_author_user_id"
    t.index ["base_kit_revision_id"], name: "index_kit_change_proposals_on_base_kit_revision_id"
    t.index ["resulting_kit_revision_id"], name: "index_kit_change_proposals_on_resulting_kit_revision_id"
    t.index ["reviewed_by_id"], name: "index_kit_change_proposals_on_reviewed_by_id"
    t.index ["tenant_id", "status"], name: "index_kit_change_proposals_on_tenant_id_and_status"
    t.index ["tenant_id"], name: "index_kit_change_proposals_on_tenant_id"
  end

  create_table "kit_revisions", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.integer "version", null: false
    t.string "status", default: "draft", null: false
    t.string "label"
    t.jsonb "snapshot", default: {}, null: false
    t.jsonb "ops_log", default: [], null: false
    t.datetime "published_at"
    t.bigint "published_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["published_by_id"], name: "index_kit_revisions_on_published_by_id"
    t.index ["tenant_id", "status"], name: "index_kit_revisions_on_tenant_id_and_status"
    t.index ["tenant_id", "version"], name: "index_kit_revisions_on_tenant_id_and_version", unique: true
    t.index ["tenant_id"], name: "index_kit_revisions_on_tenant_id"
  end

  create_table "kit_upgrade_offers", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_revision_id", null: false
    t.bigint "from_kit_revision_id", null: false
    t.bigint "to_kit_revision_id", null: false
    t.bigint "offered_by_id", null: false
    t.bigint "resolved_by_id"
    t.string "status", default: "pending", null: false
    t.jsonb "impact_preview", default: {}, null: false
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bid_revision_id"], name: "index_kit_upgrade_offers_on_bid_revision_id"
    t.index ["from_kit_revision_id"], name: "index_kit_upgrade_offers_on_from_kit_revision_id"
    t.index ["offered_by_id"], name: "index_kit_upgrade_offers_on_offered_by_id"
    t.index ["resolved_by_id"], name: "index_kit_upgrade_offers_on_resolved_by_id"
    t.index ["tenant_id", "bid_revision_id", "status"], name: "index_kit_upgrade_offers_on_tenant_revision_status"
    t.index ["tenant_id"], name: "index_kit_upgrade_offers_on_tenant_id"
    t.index ["to_kit_revision_id"], name: "index_kit_upgrade_offers_on_to_kit_revision_id"
  end

  create_table "proposal_artifacts", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_revision_id", null: false
    t.bigint "proposal_template_id", null: false
    t.integer "template_version", null: false
    t.text "rendered_html", null: false
    t.jsonb "data_snapshot", default: {}, null: false
    t.datetime "generated_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bid_revision_id"], name: "index_proposal_artifacts_on_bid_revision_id"
    t.index ["proposal_template_id"], name: "index_proposal_artifacts_on_proposal_template_id"
    t.index ["tenant_id"], name: "index_proposal_artifacts_on_tenant_id"
  end

  create_table "proposal_templates", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "kit_revision_id", null: false
    t.string "code", null: false
    t.string "name", null: false
    t.integer "template_version", default: 1, null: false
    t.text "body_html", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kit_revision_id", "code"], name: "index_proposal_templates_on_kit_revision_id_and_code", unique: true
    t.index ["kit_revision_id"], name: "index_proposal_templates_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_proposal_templates_on_tenant_id"
  end

  create_table "quote_packages", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_revision_id", null: false
    t.string "name", null: false
    t.string "scope_description"
    t.datetime "due_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bid_revision_id", "name"], name: "index_quote_packages_on_bid_revision_id_and_name"
    t.index ["bid_revision_id"], name: "index_quote_packages_on_bid_revision_id"
    t.index ["tenant_id"], name: "index_quote_packages_on_tenant_id"
  end

  create_table "quotes", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_revision_id", null: false
    t.string "vendor_name", null: false
    t.decimal "amount", precision: 18, scale: 2, default: "0.0", null: false
    t.string "status", default: "received", null: false
    t.boolean "replaces_self_perform", default: false, null: false
    t.text "decision_reason"
    t.jsonb "scope_links", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "quote_package_id"
    t.text "notes"
    t.date "valid_until"
    t.index ["bid_revision_id"], name: "index_quotes_on_bid_revision_id"
    t.index ["quote_package_id"], name: "index_quotes_on_quote_package_id"
    t.index ["tenant_id"], name: "index_quotes_on_tenant_id"
  end

  create_table "resources", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "kit_revision_id", null: false
    t.bigint "burden_table_id"
    t.string "code", null: false
    t.string "description", null: false
    t.string "resource_class", null: false
    t.string "unit", default: "HR", null: false
    t.decimal "base_rate", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "operating_rate", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "ownership_rate", precision: 18, scale: 4, default: "0.0", null: false
    t.decimal "standby_rate", precision: 18, scale: 4, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["burden_table_id"], name: "index_resources_on_burden_table_id"
    t.index ["kit_revision_id", "code"], name: "index_resources_on_kit_revision_id_and_code", unique: true
    t.index ["kit_revision_id"], name: "index_resources_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_resources_on_tenant_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "shift_calendars", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "kit_revision_id", null: false
    t.string "code", null: false
    t.string "description"
    t.decimal "default_shift_hrs", precision: 18, scale: 4, default: "8.0", null: false
    t.decimal "st_hrs_per_shift", precision: 18, scale: 4, default: "8.0", null: false
    t.decimal "ot_hrs_per_shift", precision: 18, scale: 4, default: "0.0", null: false
    t.integer "days_per_week", default: 5, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kit_revision_id", "code"], name: "index_shift_calendars_on_kit_revision_id_and_code", unique: true
    t.index ["kit_revision_id"], name: "index_shift_calendars_on_kit_revision_id"
    t.index ["tenant_id"], name: "index_shift_calendars_on_tenant_id"
  end

  create_table "spread_allocations", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.bigint "bid_revision_id", null: false
    t.bigint "source_bid_item_id", null: false
    t.string "method", default: "pro_rata_cost", null: false
    t.decimal "amount", precision: 18, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bid_revision_id"], name: "index_spread_allocations_on_bid_revision_id"
    t.index ["source_bid_item_id"], name: "index_spread_allocations_on_source_bid_item_id"
    t.index ["tenant_id"], name: "index_spread_allocations_on_tenant_id"
  end

  create_table "tenants", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.boolean "agent_connector_enabled", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_tenants_on_slug", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "role", default: "estimator", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "otp_secret"
    t.datetime "otp_enabled_at"
    t.index ["tenant_id", "email_address"], name: "index_users_on_tenant_id_and_email_address", unique: true
    t.index ["tenant_id"], name: "index_users_on_tenant_id"
  end

  create_table "workspace_profiles", force: :cascade do |t|
    t.bigint "tenant_id", null: false
    t.string "scope", null: false
    t.string "division_key"
    t.bigint "user_id"
    t.jsonb "settings", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "scope", "division_key", "user_id"], name: "index_workspace_profiles_unique_scope", unique: true
    t.index ["tenant_id"], name: "index_workspace_profiles_on_tenant_id"
    t.index ["user_id"], name: "index_workspace_profiles_on_user_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "activities", "bid_items"
  add_foreign_key "activities", "tenants"
  add_foreign_key "activity_resources", "activities"
  add_foreign_key "activity_resources", "resources"
  add_foreign_key "activity_resources", "tenants"
  add_foreign_key "agent_tokens", "tenants"
  add_foreign_key "agent_tokens", "users", column: "created_by_user_id"
  add_foreign_key "assemblies", "kit_revisions"
  add_foreign_key "assemblies", "tenants"
  add_foreign_key "audit_events", "tenants"
  add_foreign_key "audit_events", "users"
  add_foreign_key "bid_items", "bid_revisions"
  add_foreign_key "bid_items", "tenants"
  add_foreign_key "bid_revisions", "bids"
  add_foreign_key "bid_revisions", "kit_revisions"
  add_foreign_key "bid_revisions", "tenants"
  add_foreign_key "bid_summaries", "bid_revisions"
  add_foreign_key "bid_summaries", "tenants"
  add_foreign_key "bids", "tenants"
  add_foreign_key "burden_tables", "kit_revisions"
  add_foreign_key "burden_tables", "tenants"
  add_foreign_key "cost_codes", "kit_revisions"
  add_foreign_key "cost_codes", "tenants"
  add_foreign_key "crew_members", "crews"
  add_foreign_key "crew_members", "resources"
  add_foreign_key "crew_members", "tenants"
  add_foreign_key "crews", "kit_revisions"
  add_foreign_key "crews", "shift_calendars", column: "default_shift_calendar_id"
  add_foreign_key "crews", "tenants"
  add_foreign_key "estimate_assist_runs", "bid_revisions"
  add_foreign_key "estimate_assist_runs", "tenants"
  add_foreign_key "estimate_assist_runs", "users", column: "requested_by_id"
  add_foreign_key "formula_rules", "kit_revisions"
  add_foreign_key "formula_rules", "tenants"
  add_foreign_key "kit_change_proposals", "kit_revisions", column: "base_kit_revision_id"
  add_foreign_key "kit_change_proposals", "kit_revisions", column: "resulting_kit_revision_id"
  add_foreign_key "kit_change_proposals", "tenants"
  add_foreign_key "kit_change_proposals", "users", column: "author_user_id"
  add_foreign_key "kit_change_proposals", "users", column: "reviewed_by_id"
  add_foreign_key "kit_revisions", "tenants"
  add_foreign_key "kit_revisions", "users", column: "published_by_id"
  add_foreign_key "kit_upgrade_offers", "bid_revisions"
  add_foreign_key "kit_upgrade_offers", "kit_revisions", column: "from_kit_revision_id"
  add_foreign_key "kit_upgrade_offers", "kit_revisions", column: "to_kit_revision_id"
  add_foreign_key "kit_upgrade_offers", "tenants"
  add_foreign_key "kit_upgrade_offers", "users", column: "offered_by_id"
  add_foreign_key "kit_upgrade_offers", "users", column: "resolved_by_id"
  add_foreign_key "proposal_artifacts", "bid_revisions"
  add_foreign_key "proposal_artifacts", "proposal_templates"
  add_foreign_key "proposal_artifacts", "tenants"
  add_foreign_key "proposal_templates", "kit_revisions"
  add_foreign_key "proposal_templates", "tenants"
  add_foreign_key "quote_packages", "bid_revisions"
  add_foreign_key "quote_packages", "tenants"
  add_foreign_key "quotes", "bid_revisions"
  add_foreign_key "quotes", "quote_packages"
  add_foreign_key "quotes", "tenants"
  add_foreign_key "resources", "burden_tables"
  add_foreign_key "resources", "kit_revisions"
  add_foreign_key "resources", "tenants"
  add_foreign_key "sessions", "users"
  add_foreign_key "shift_calendars", "kit_revisions"
  add_foreign_key "shift_calendars", "tenants"
  add_foreign_key "spread_allocations", "bid_items", column: "source_bid_item_id"
  add_foreign_key "spread_allocations", "bid_revisions"
  add_foreign_key "spread_allocations", "tenants"
  add_foreign_key "users", "tenants"
  add_foreign_key "workspace_profiles", "tenants"
  add_foreign_key "workspace_profiles", "users"
end
