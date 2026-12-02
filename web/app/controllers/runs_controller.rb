class RunsController < ApplicationController
  before_action :require_operator, only: [ :new, :create ]
  before_action :load_target_scopes, only: [ :new, :create ]

  def index
    @runs = ModuleRun.includes(:target_scope, :user).order(created_at: :desc).limit(100)
  end

  def show
    @run = ModuleRun.includes(:target_scope, :user, :audit_events).find(params[:id])
    @audit_events = @run.audit_events.recent
  end

  def new
    load_module_metadata
    @run = Current.user.module_runs.new(
      module_type: params[:type],
      fullname: params[:fullname],
      rhosts: "127.0.0.1",
      rport: @module.dig("default_options", "RPORT") || 80,
      idempotency_key: SecureRandom.uuid
    )
  rescue MsfRpc::Error, ArgumentError => e
    @error = e.message
    @run ||= Current.user.module_runs.new
    render :new, status: :unprocessable_content
  end

  def create
    @run = Current.user.module_runs.find_or_initialize_by(idempotency_key: run_params[:idempotency_key])
    return redirect_to run_path(@run) if @run.persisted?

    @run.assign_attributes(run_params.except(:idempotency_key))
    load_module_metadata

    return render_new_with_errors unless @run.valid?

    unless params[:confirmation] == "1"
      @run.errors.add(:base, "Confirm that this check is authorized for the selected target")
      return render_new_with_errors
    end

    unless module_supports_check?
      @run.errors.add(:fullname, "does not support module.check or does not match RPC metadata")
      return render_new_with_errors
    end

    @run.save!
    record_creation_audit
    RunCheckJob.perform_later(@run.id)
    redirect_to run_path(@run), notice: "Check queued in the background."
  rescue MsfRpc::Error, ArgumentError => e
    @error = e.message
    render_new_with_errors
  end

  private

  def run_params
    params.require(:module_run).permit(:module_type, :fullname, :rhosts, :rport, :target_scope_id, :idempotency_key)
  end

  def load_target_scopes
    @target_scopes = TargetScope.enabled.order(:name)
  end

  def load_module_metadata
    @module = MsfRpc::Configuration.client.module_info(params.dig(:module_run, :module_type) || params[:type], params.dig(:module_run, :fullname) || params[:fullname])
  end

  def module_supports_check?
    @module["check"] == true && @module["type"] == @run.module_type && @module["fullname"] == @run.fullname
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
        fullname: @run.fullname,
        rhosts: @run.rhosts,
        rport: @run.rport,
        target_scope: @run.target_scope.name
      }
    )
  end
end
