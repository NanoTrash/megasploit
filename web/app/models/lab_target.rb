require "ipaddr"

class LabTarget < ApplicationRecord
  SCHEMES = %w[http https tcp].freeze
  PURPOSES = %w[vulnerable patched other].freeze
  ALLOWED_NETWORKS = %w[127.0.0.0/8 10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 169.254.0.0/16 ::1/128 fc00::/7 fe80::/10].map { |network| IPAddr.new(network) }.freeze

  belongs_to :lab
  belongs_to :target_scope, optional: true

  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :lab_id }
  validates :host, presence: true, length: { maximum: 255 }
  validates :port, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 65_535 }
  validates :scheme, inclusion: { in: SCHEMES }
  validates :purpose, inclusion: { in: PURPOSES }
  validates :expected_version, length: { maximum: 100 }, allow_blank: true
  validates :compose_service, length: { maximum: 63 }, format: { with: /\A[a-zA-Z0-9_.-]+\z/ }, allow_blank: true
  validates :health_path, presence: true, length: { maximum: 1000 }, format: { with: %r{\A/[^\r\n]*\z} }
  validate :host_is_local_or_private

  def endpoint
    return "#{scheme}://#{host}:#{port}" unless host.include?(":")

    "#{scheme}://[#{host}]:#{port}"
  end

  private

  def host_is_local_or_private
    address = IPAddr.new(host)
    errors.add(:host, "must be a loopback, private, or link-local IP address") unless ALLOWED_NETWORKS.any? { |network| network.include?(address) }
  rescue IPAddr::InvalidAddressError
    errors.add(:host, "must be an IP address, not a hostname")
  end
end
