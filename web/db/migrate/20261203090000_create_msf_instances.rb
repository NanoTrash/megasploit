class CreateMsfInstances < ActiveRecord::Migration[8.1]
  def change
    create_table :msf_instances do |t|
      t.string :singleton_key, null: false, default: "default"
      t.string :name, null: false
      t.string :base_url, null: false
      t.text :api_token, null: false
      t.string :ca_file
      t.timestamps
    end

    add_index :msf_instances, :singleton_key, unique: true
  end
end
