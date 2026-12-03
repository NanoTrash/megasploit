require "ipaddr"

class TargetScope < ApplicationRecord
  belongs_to :creator, class_name: "User"
  has_many :module_runs, dependent: :restrict_with_error
  has_many :lab_targets, dependent: :restrict_with_error

  scope :enabled, -> { where(enabled: true) }

  validates :name, presence: true, length: { maximum: 80 }
  validates :targets_text, :ports_text, presence: true
  validate :validate_targets_and_ports

  def target_ranges
    target_entries.map { |entry| IPAddr.new(entry) }
  end

  def allowed_ports
    ports_text.to_s.split(",").map { |port| port.strip.to_i }
  end

  def allows_host?(host)
    address = IPAddr.new(host)
    target_ranges.any? { |range| range.include?(address) }
  rescue IPAddr::InvalidAddressError
    false
  end

  def allows_port?(port)
    allowed_ports.include?(port.to_i)
  end

  def allows?(host, port)
    enabled? && allows_host?(host) && allows_port?(port)
  end

  private

  def target_entries
    targets_text.to_s.split(/[\s,]+/).reject(&:empty?)
  end

  def validate_targets_and_ports
    if target_entries.empty? || target_entries.any? { |entry| invalid_ip?(entry) }
      errors.add(:targets_text, "must contain only IPv4/IPv6 addresses or CIDR ranges")
    end

    if allowed_ports.empty? || allowed_ports.any? { |port| port < 1 || port > 65_535 }
      errors.add(:ports_text, "must contain only ports between 1 and 65535")
    end
  end

  def invalid_ip?(entry)
    IPAddr.new(entry)
    false
  rescue IPAddr::InvalidAddressError
    true
  end
end
