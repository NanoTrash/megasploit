class CreateModuleRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :module_runs do |t|
      t.references :user, null: false, foreign_key: true
      t.references :target_scope, null: false, foreign_key: true
      t.string :module_type, null: false
      t.string :fullname, null: false
      t.string :rhosts, null: false
      t.integer :rport, null: false
      t.string :state, null: false, default: "queued"
      t.string :idempotency_key, null: false
      t.string :rpc_uuid
      t.integer :rpc_job_id
      t.jsonb :result, null: false, default: {}
      t.string :error
      t.datetime :started_at
      t.datetime :finished_at
      t.timestamps
    end

    add_index :module_runs, :idempotency_key, unique: true
    add_index :module_runs, :rpc_uuid, unique: true
    add_index :module_runs, :state
    add_index :module_runs, :created_at
  end
end
