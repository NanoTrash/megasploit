class AddLabVerificationToModuleRuns < ActiveRecord::Migration[8.1]
  def change
    add_column :labs, :exploit_stop_services_text, :text, null: false, default: ""
    add_reference :lab_targets, :target_scope, foreign_key: true, null: true

    add_column :module_runs, :action, :string, null: false, default: "check"
    add_reference :module_runs, :lab_target, foreign_key: true, null: true
    add_column :module_runs, :payload, :string
    add_column :module_runs, :module_options, :jsonb, null: false, default: {}
    add_column :module_runs, :session_id, :integer
    add_column :module_runs, :session_info, :jsonb, null: false, default: {}
    add_column :module_runs, :session_closed, :boolean, null: false, default: false
  end
end
