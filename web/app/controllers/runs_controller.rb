class RunsController < ApplicationController
  before_action :require_operator, only: [ :new, :create ]
  before_action :load_target_scopes, only: [ :new, :create ]
  before_action :load_lab_target, only: [ :new, :create ]

  DEFAULT_EXPLOIT_OPTIONS = {
    "LHOST" => "169.254.1.2",
    "LPORT" => "4444",
    "ReverseListenerBindAddress" => "0.0.0.0",
    "SRVHOST" => "0.0.0.0",
    "SRVPORT" => "9100",
    "URIHOST" => "169.254.1.2",
    "URIPORT" => "9100",
    "POSTID" => "1",
    "TARGETURI" => "/",
    "SSL" => false,
    "VERBOSE" => true,
    "ForceExploit" => false,
    "AutoCheck" => true
  }.freeze
  PAYLOAD_OPTIONS = %w[LHOST LPORT ReverseListenerBindAddress].freeze

  def index
    @runs = ModuleRun.includes(:target_scope, :lab_target, :user).order(created_at: :desc).limit(100)
  end

  def show
    @run = ModuleRun.includes(:target_scope, :lab_target, :user, :audit_events).find(params[:id])
    @audit_events = @run.audit_events.recent
  end

  def new
    type = params[:type].to_s
    fullname = canonical_fullname(type, params[:fullname])
    load_module_metadata(type, fullname)
    load_payloads(fullname) if requested_action == "exploit"

    @run = Current.user.module_runs.new(
      action: requested_action,
      module_type: type,
      fullname: fullname,
      lab_target: @lab_target,
      rhosts: @lab_target&.host || "127.0.0.1",
      rport: @lab_target&.port || @module.dig("default_options", "RPORT") || 80,
      target_scope_id: @lab_target&.target_scope_id,
      payload: default_payload,
      module_options: default_module_options,
      idempotency_key: SecureRandom.uuid
    )
    @run.errors.add(:lab_target, "must be selected for exploit execution") if @run.exploit? && @lab_target.nil?
  rescue MsfRpc::Error, ArgumentError => e
    @error = e.message
    @run ||= Current.user.module_runs.new
    render :new, status: :unprocessable_content
  end

  def create
    @run = Current.user.module_runs.find_or_initialize_by(idempotency_key: run_params[:idempotency_key])
    return redirect_to run_path(@run) if @run.persisted?

    @run.assign_attributes(run_params.except(:idempotency_key))
    @run.fullname = canonical_fullname(@run.module_type, @run.fullname)
    load_module_metadata(@run.module_type, @run.fullname)
    load_payloads(@run.fullname) if @run.exploit?
    @run.module_options = normalize_module_options(@run.module_options)

    return render_new_with_errors unless @run.valid?

    unless params[:confirmation] == "1"
      @run.errors.add(:base, "Confirm that this #{@run.action} is authorized for the selected lab target")
      return render_new_with_errors
    end

    unless module_supports_action?
      @run.errors.add(:fullname, "does not support the requested action, payload, or does not match RPC metadata")
      return render_new_with_errors
    end

    @run.save!
    record_creation_audit
    RunModuleJob.perform_later(@run.id)
    redirect_to run_path(@run), notice: "#{@run.action.capitalize} queued in the background."
  rescue MsfRpc::Error, ArgumentError => e
    @error = e.message
    render_new_with_errors
  end

  private

  def run_params
    params.require(:module_run).permit(:action, :module_type, :fullname, :rhosts, :rport, :target_scope_id, :lab_target_id, :payload, :idempotency_key, module_options: ModuleRun::ALLOWED_MODULE_OPTIONS)
  end

  def requested_action
    value = params.dig(:module_run, :action) || params[:operation]
    value == "exploit" ? "exploit" : "check"
  end

  def canonical_fullname(type, fullname)
    value = fullname.to_s
    value.start_with?("#{type}/") ? value : "#{type}/#{value}"
  end

  def load_target_scopes
    @target_scopes = TargetScope.enabled.order(:name)
  end

  def load_lab_target
    id = params[:lab_target_id] || params.dig(:module_run, :lab_target_id)
    @lab_target = LabTarget.find_by(id: id) if id.present?
  end

  def load_module_metadata(type, fullname)
    @module = MsfRpc::Configuration.client.module_info(type, fullname)
  end

  def load_payloads(fullname)
    @payloads = MsfRpc::Configuration.client.compatible_payloads(fullname)
  end

  def default_payload
    return if @payloads.blank?

    @payloads.include?("php/meterpreter/reverse_tcp") ? "php/meterpreter/reverse_tcp" : @payloads.first
  end

  def default_module_options
    return {} unless requested_action == "exploit"

    DEFAULT_EXPLOIT_OPTIONS.select do |name, _|
      PAYLOAD_OPTIONS.include?(name) || @module.fetch("options", {}).key?(name)
    end
  end

  def normalize_module_options(options)
    options.to_h.each_with_object({}) do |(name, value), normalized|
      normalized[name] = if ModuleRun::BOOLEAN_OPTIONS.include?(name)
        ActiveModel::Type::Boolean.new.cast(value)
      else
        value.to_s
      end
    end
  end

  def module_supports_action?
    return false unless @module["type"] == @run.module_type && @module["fullname"] == @run.fullname
    return @module["check"] == true unless @run.exploit?

    @run.module_type == "exploit" && @payloads.include?(@run.payload)
  end

  def render_new_with_errors
    render :new, status: :unprocessable_content
  end

  def record_creation_audit
    AuditEvent.create!(
      user: Current.user,
      auditable: @run,
      action: "module_run.created",
      metadata: {
        action: @run.action,
        fullname: @run.fullname,
        rhosts: @run.rhosts,
        rport: @run.rport,
        target_scope: @run.target_scope.name,
        lab_target: @run.lab_target&.name,
        payload: @run.payload
      }.compact
    )
  end
end
