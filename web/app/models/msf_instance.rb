class MsfInstance < ApplicationRecord
  SINGLETON_KEY = "default".freeze

  encrypts :api_token

  attr_readonly :singleton_key

  has_many :audit_events, as: :auditable, dependent: :restrict_with_error

  before_validation :set_singleton_key

  validates :name, presence: true, length: { maximum: 80 }
  validates :base_url, presence: true, length: { maximum: 2048 }
  validates :api_token, presence: true, length: { maximum: 4096 }
  validates :ca_file, length: { maximum: 4096 }, allow_blank: true
  validates :singleton_key, inclusion: { in: [ SINGLETON_KEY ] }, uniqueness: true
  validate :base_url_is_safe

  def self.current
    find_by(singleton_key: SINGLETON_KEY)
  end

  private

  def set_singleton_key
    self.singleton_key ||= SINGLETON_KEY
  end

  def base_url_is_safe
    MsfRpc::Client.parse_base_url(base_url)
  rescue ArgumentError => e
    errors.add(:base_url, e.message)
  end
end
