class User < ApplicationRecord
  enum :role, { viewer: 0, operator: 1, admin: 2 }, default: :viewer

  has_secure_password
  has_many :sessions, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }
end
