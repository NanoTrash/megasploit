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

ActiveRecord::Schema[8.1].define(version: 2026_12_03_230000) do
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

  create_table "lab_targets", force: :cascade do |t|
    t.bigint "lab_id", null: false
    t.string "name", null: false
    t.string "host", null: false
    t.integer "port", null: false
    t.string "scheme", default: "http", null: false
    t.string "purpose", default: "other", null: false
    t.string "expected_version"
    t.string "health_path", default: "/", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "target_scope_id"
    t.string "compose_service"
    t.index ["lab_id", "name"], name: "index_lab_targets_on_lab_id_and_name", unique: true
    t.index ["lab_id"], name: "index_lab_targets_on_lab_id"
    t.index ["target_scope_id"], name: "index_lab_targets_on_target_scope_id"
  end

  create_table "labs", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.string "working_directory", null: false
    t.string "project_name", null: false
    t.text "compose_files_text", default: "docker-compose.yml", null: false
    t.text "services_text", default: "", null: false
    t.string "operation"
    t.string "operation_state", default: "idle", null: false
    t.string "operation_token"
    t.text "operation_output"
    t.datetime "operation_started_at"
    t.datetime "operation_finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "exploit_stop_services_text", default: "", null: false
    t.string "verification_module"
    t.string "verification_action", default: "exploit", null: false
    t.text "verification_options_text", default: "", null: false
    t.jsonb "operation_steps", default: [], null: false
    t.index ["name"], name: "index_labs_on_name", unique: true
    t.index ["operation_token"], name: "index_labs_on_operation_token", unique: true
    t.index ["project_name"], name: "index_labs_on_project_name", unique: true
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
    t.string "action", default: "check", null: false
    t.bigint "lab_target_id"
    t.string "payload"
    t.jsonb "module_options", default: {}, null: false
    t.integer "session_id"
    t.jsonb "session_info", default: {}, null: false
    t.boolean "session_closed", default: false, null: false
    t.index ["created_at"], name: "index_module_runs_on_created_at"
    t.index ["idempotency_key"], name: "index_module_runs_on_idempotency_key", unique: true
    t.index ["lab_target_id"], name: "index_module_runs_on_lab_target_id"
    t.index ["rpc_uuid"], name: "index_module_runs_on_rpc_uuid", unique: true
    t.index ["state"], name: "index_module_runs_on_state"
    t.index ["target_scope_id"], name: "index_module_runs_on_target_scope_id"
    t.index ["user_id"], name: "index_module_runs_on_user_id"
  end

  create_table "msf_instances", force: :cascade do |t|
    t.string "singleton_key", default: "default", null: false
    t.string "name", null: false
    t.string "base_url", null: false
    t.text "api_token", null: false
    t.string "ca_file"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["singleton_key"], name: "index_msf_instances_on_singleton_key", unique: true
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
  add_foreign_key "lab_targets", "labs"
  add_foreign_key "lab_targets", "target_scopes"
  add_foreign_key "module_runs", "lab_targets"
  add_foreign_key "module_runs", "target_scopes"
  add_foreign_key "module_runs", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "target_scopes", "users", column: "creator_id"
end
