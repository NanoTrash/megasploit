require "ipaddr"

class ModuleRun < ApplicationRecord
  STATES = %w[queued dispatching running completed failed unknown].freeze
  ACTIONS = %w[check exploit].freeze
  ALLOWED_MODULE_OPTIONS = %w[POSTID TARGETURI VHOST SSL SRVHOST SRVPORT URIHOST URIPORT LHOST LPORT ReverseListenerBindAddress VERBOSE ForceExploit AutoCheck].freeze
  PORT_OPTIONS = %w[SRVPORT URIPORT LPORT].freeze
  INTEGER_OPTIONS = %w[POSTID].freeze
  BOOLEAN_OPTIONS = %w[SSL VERBOSE ForceExploit AutoCheck].freeze
  CALLBACK_IP_OPTIONS = %w[LHOST URIHOST].freeze
  BIND_IP_OPTIONS = %w[SRVHOST ReverseListenerBindAddress].freeze

  belongs_to :user
  belongs_to :target_scope
  belongs_to :lab_target, optional: true
  has_many :audit_events, as: :auditable, dependent: :destroy

  before_validation :apply_lab_target
  before_validation do
    self.idempotency_key ||= SecureRandom.uuid
    self.state ||= "queued"
  end

  validates :action, inclusion: { in: ACTIONS }
  validates :module_type, inclusion: { in: %w[exploit auxiliary] }
  validates :fullname, format: { with: /\A[a-z0-9_]+\/[a-z0-9_\/]+\z/ }
  validates :rhosts, presence: true
  validates :rport, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 65_535 }
  validates :state, inclusion: { in: STATES }
  validates :idempotency_key, presence: true, uniqueness: true
  validates :payload, presence: true, format: { with: /\A[a-z0-9_\/-]+\z/ }, if: :exploit?
  validate :exploit_requires_lab
  validate :module_options_are_safe
  validate :target_is_allowed

  def exploit?
    action == "exploit"
  end

  def check_options
    {
      "RHOSTS" => rhosts,
      "RPORT" => rport.to_s
    }
  end

  def rpc_options
    return check_options unless exploit?

    module_options.merge(check_options, "PAYLOAD" => payload)
  end

  private

  def apply_lab_target
    return unless lab_target

    self.target_scope = lab_target.target_scope
    self.rhosts = lab_target.host
    self.rport = lab_target.port
  end

  def exploit_requires_lab
    errors.add(:lab_target, "is required for exploit execution") if exploit? && lab_target.nil?
    errors.add(:module_type, "must be exploit for exploit execution") if exploit? && module_type != "exploit"
  end

  def module_options_are_safe
    module_options.to_h.each do |name, value|
      unless ALLOWED_MODULE_OPTIONS.include?(name)
        errors.add(:module_options, "contains unsupported option #{name}")
        next
      end

      unless value.is_a?(String) || value.is_a?(Numeric) || value == true || value == false
        errors.add(:module_options, "#{name} must be a scalar value")
        next
      end

      errors.add(:module_options, "#{name} is too long") if value.to_s.length > 500
      validate_port_option(name, value) if PORT_OPTIONS.include?(name)
      validate_positive_integer_option(name, value) if INTEGER_OPTIONS.include?(name)
      validate_boolean_option(name, value) if BOOLEAN_OPTIONS.include?(name)
      validate_ip_option(name, value) if CALLBACK_IP_OPTIONS.include?(name)
      validate_ip_option(name, value, allow_unspecified: true) if BIND_IP_OPTIONS.include?(name)
    end
  end

  def validate_port_option(name, value)
    port = Integer(value.to_s, 10)
    errors.add(:module_options, "#{name} must be between 1 and 65535") unless port.between?(1, 65_535)
  rescue ArgumentError
    errors.add(:module_options, "#{name} must be an integer")
  end

  def validate_positive_integer_option(name, value)
    errors.add(:module_options, "#{name} must be a positive integer") unless Integer(value.to_s, 10).positive?
  rescue ArgumentError
    errors.add(:module_options, "#{name} must be an integer")
  end

  def validate_boolean_option(name, value)
    errors.add(:module_options, "#{name} must be boolean") unless [ true, false, "true", "false", "1", "0", 1, 0 ].include?(value)
  end

  def validate_ip_option(name, value, allow_unspecified: false)
    address = IPAddr.new(value.to_s)
    unspecified = address == IPAddr.new("0.0.0.0") || address == IPAddr.new("::")
    allowed = LabTarget::ALLOWED_NETWORKS.any? { |network| network.include?(address) }
    errors.add(:module_options, "#{name} must be a local/private IP") unless allowed || (allow_unspecified && unspecified)
  rescue IPAddr::InvalidAddressError
    errors.add(:module_options, "#{name} must be an IP address")
  end

  def target_is_allowed
    return if target_scope&.allows?(rhosts, rport)

    errors.add(:rhosts, "and RPORT must be inside the enabled target scope")
  end
end
