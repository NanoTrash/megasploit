class CreateTargetScopes < ActiveRecord::Migration[8.1]
  def change
    create_table :target_scopes do |t|
      t.references :creator, null: false, foreign_key: { to_table: :users }
      t.string :name, null: false
      t.text :targets_text, null: false
      t.string :ports_text, null: false
      t.boolean :enabled, null: false, default: true
      t.timestamps
    end
  end
end
