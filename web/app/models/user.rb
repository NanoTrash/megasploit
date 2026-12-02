class User < ApplicationRecord
  enum :role, { viewer: 0, operator: 1, admin: 2 }, default: :viewer

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :target_scopes, foreign_key: :creator_id, dependent: :restrict_with_error
  has_many :module_runs, dependent: :destroy
  has_many :audit_events, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }
end
