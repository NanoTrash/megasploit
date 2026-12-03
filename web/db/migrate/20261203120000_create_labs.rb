class CreateLabs < ActiveRecord::Migration[8.1]
  def change
    create_table :labs do |t|
      t.string :name, null: false
      t.text :description
      t.string :working_directory, null: false
      t.string :project_name, null: false
      t.text :compose_files_text, null: false, default: "docker-compose.yml"
      t.text :services_text, null: false, default: ""
      t.string :operation
      t.string :operation_state, null: false, default: "idle"
      t.string :operation_token
      t.text :operation_output
      t.datetime :operation_started_at
      t.datetime :operation_finished_at
      t.timestamps
    end

    add_index :labs, :name, unique: true
    add_index :labs, :project_name, unique: true
    add_index :labs, :operation_token, unique: true

    create_table :lab_targets do |t|
      t.references :lab, null: false, foreign_key: true
      t.string :name, null: false
      t.string :host, null: false
      t.integer :port, null: false
      t.string :scheme, null: false, default: "http"
      t.string :purpose, null: false, default: "other"
      t.string :expected_version
      t.string :health_path, null: false, default: "/"
      t.timestamps
    end

    add_index :lab_targets, [ :lab_id, :name ], unique: true
  end
end
