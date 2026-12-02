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

ActiveRecord::Schema[8.1].define(version: 2026_12_02_040200) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "audit_events", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "auditable_type", null: false
    t.bigint "auditable_id", null: false
    t.string "action", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "created_at", null: false
    t.index ["auditable_type", "auditable_id"], name: "index_audit_events_on_auditable"
    t.index ["created_at"], name: "index_audit_events_on_created_at"
    t.index ["user_id"], name: "index_audit_events_on_user_id"
  end

  create_table "module_runs", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "target_scope_id", null: false
    t.string "module_type", null: false
    t.string "fullname", null: false
    t.string "rhosts", null: false
    t.integer "rport", null: false
    t.string "state", default: "queued", null: false
    t.string "idempotency_key", null: false
    t.string "rpc_uuid"
    t.integer "rpc_job_id"
    t.jsonb "result", default: {}, null: false
    t.string "error"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_module_runs_on_created_at"
    t.index ["idempotency_key"], name: "index_module_runs_on_idempotency_key", unique: true
    t.index ["rpc_uuid"], name: "index_module_runs_on_rpc_uuid", unique: true
    t.index ["state"], name: "index_module_runs_on_state"
    t.index ["target_scope_id"], name: "index_module_runs_on_target_scope_id"
    t.index ["user_id"], name: "index_module_runs_on_user_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "target_scopes", force: :cascade do |t|
    t.bigint "creator_id", null: false
    t.string "name", null: false
    t.text "targets_text", null: false
    t.string "ports_text", null: false
    t.boolean "enabled", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["creator_id"], name: "index_target_scopes_on_creator_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role", default: 0, null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "audit_events", "users"
  add_foreign_key "module_runs", "target_scopes"
  add_foreign_key "module_runs", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "target_scopes", "users", column: "creator_id"
end
