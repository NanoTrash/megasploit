class AddQuickVerificationToLabs < ActiveRecord::Migration[8.1]
  def change
    add_column :labs, :verification_module, :string
    add_column :labs, :verification_action, :string, null: false, default: "exploit"
    add_column :labs, :verification_options_text, :text, null: false, default: ""
  end
end
