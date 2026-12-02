class ModuleRun < ApplicationRecord
  STATES = %w[queued dispatching running completed failed unknown].freeze

  belongs_to :user
  belongs_to :target_scope
  has_many :audit_events, as: :auditable, dependent: :destroy

  validates :module_type, inclusion: { in: %w[exploit auxiliary] }
  validates :fullname, format: { with: /\A[a-z0-9_]+\/[a-z0-9_\/]+\z/ }
  validates :rhosts, presence: true
  validates :rport, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 65_535 }
  validates :state, inclusion: { in: STATES }
  validates :idempotency_key, presence: true, uniqueness: true
  validate :target_is_allowed

  before_validation do
    self.idempotency_key ||= SecureRandom.uuid
    self.state ||= "queued"
  end

  def check_options
    {
      "RHOSTS" => rhosts,
      "RPORT" => rport.to_s
    }
  end

  private

  def target_is_allowed
    return if target_scope&.allows?(rhosts, rport)

    errors.add(:rhosts, "and RPORT must be inside the enabled target scope")
  end
end
