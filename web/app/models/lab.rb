class Lab < ApplicationRecord
  OPERATIONS = %w[start stop restart reset reset_stop prepare].freeze
  OPERATION_STATES = %w[idle running succeeded failed].freeze

  has_many :lab_targets, dependent: :destroy

  before_validation :set_project_name

  validates :name, presence: true, uniqueness: true, length: { maximum: 80 }
  validates :description, length: { maximum: 2000 }, allow_blank: true
  validates :working_directory, presence: true, length: { maximum: 4096 }
  validates :project_name, presence: true, uniqueness: true, length: { maximum: 63 }, format: { with: /\A[a-z0-9][a-z0-9_-]*\z/ }
  validates :compose_files_text, presence: true, length: { maximum: 2000 }
  validates :services_text, :exploit_stop_services_text, length: { maximum: 2000 }
  validates :operation, inclusion: { in: OPERATIONS }, allow_nil: true
  validates :operation_state, inclusion: { in: OPERATION_STATES }
  validates :verification_module, length: { maximum: 255 }, format: { with: /\A[a-z0-9_]+\/[a-z0-9_\/]+\z/ }, allow_blank: true
  validates :verification_action, inclusion: { in: %w[check exploit] }
  validates :verification_options_text, length: { maximum: 4000 }
  validate :working_directory_is_managed
  validate :compose_files_exist
  validate :services_are_valid
  validate :exploit_stop_services_are_valid
  validate :verification_options_are_valid

  def compose_files
    compose_files_text.to_s.split(/[\s,]+/).reject(&:empty?)
  end

  def services
    services_text.to_s.split(/[\s,]+/).reject(&:empty?)
  end

  def exploit_stop_services
    exploit_stop_services_text.to_s.split(/[\s,]+/).reject(&:empty?)
  end

  def operation_in_progress?
    operation_state == "running"
  end

  def ready_for_verification?
    operation == "prepare" && operation_state == "succeeded"
  end

  def clean_and_stopped?
    operation == "reset_stop" && operation_state == "succeeded"
  end

  def verification_configured?
    verification_module.present?
  end

  def verification_options
    verification_options_text.to_s.lines.filter_map do |line|
      match = line.strip.match(/\A([A-Za-z][A-Za-z0-9_]*)=(.*)\z/)
      [ match[1], match[2].strip ] if match
    end.to_h
  end

  def console_commands(target, exploit: verification_action == "exploit", configure: true)
    raise ArgumentError, "Target must belong to this lab" unless target.lab_id == id
    raise ArgumentError, "Quick verification is not configured" unless verification_configured?

    [
      *(configure ? [ "reload_all", "use #{verification_module}" ] : []),
      "set RHOSTS #{target.host}",
      "set RPORT #{target.port}",
      *(configure ? verification_options.map { |name, value| "set #{name} #{value}" } : []),
      "check",
      *(exploit ? [ "run" ] : [])
    ]
  end

  private

  def set_project_name
    self.project_name = name.to_s.parameterize if project_name.blank? && name.present?
  end

  def verification_options_are_valid
    lines = verification_options_text.to_s.lines.map(&:strip).reject(&:empty?)
    parsed = lines.filter_map { |line| line.match(/\A([A-Za-z][A-Za-z0-9_]*)=(.*)\z/) }

    errors.add(:verification_options_text, "must contain one NAME=value option per line") if parsed.size != lines.size
    errors.add(:verification_options_text, "requires a verification module") if lines.any? && verification_module.blank?

    names = parsed.map { |match| match[1].upcase }
    errors.add(:verification_options_text, "contains duplicate option names") if names.uniq.size != names.size
    errors.add(:verification_options_text, "gets RHOSTS and RPORT from the selected target") if names.intersect?(%w[RHOST RHOSTS RPORT])
  end

  def working_directory_is_managed
    return if working_directory.blank?

    self.working_directory = Labs::PathPolicy.directory(working_directory)
  rescue ArgumentError => e
    errors.add(:working_directory, e.message)
  end

  def compose_files_exist
    return if working_directory.blank? || compose_files.empty? || errors[:working_directory].any?

    compose_files.each do |path|
      Labs::PathPolicy.file(path, working_directory)
    rescue ArgumentError => e
      errors.add(:compose_files_text, e.message)
    end
  end

  def services_are_valid
    errors.add(:services_text, "contains an invalid Compose service name") if services.any? { |service| !service.match?(/\A[a-zA-Z0-9_.-]+\z/) }
  end

  def exploit_stop_services_are_valid
    errors.add(:exploit_stop_services_text, "contains an invalid Compose service name") if exploit_stop_services.any? { |service| !service.match?(/\A[a-zA-Z0-9_.-]+\z/) }
  end
end
