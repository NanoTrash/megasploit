class AddPrepareLabOperations < ActiveRecord::Migration[8.1]
  def change
    add_column :labs, :operation_steps, :jsonb, null: false, default: []
    add_column :lab_targets, :compose_service, :string
  end
end
