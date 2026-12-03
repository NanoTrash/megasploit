class LabsController < ApplicationController
  before_action :set_lab, only: [ :show, :edit, :update, :destroy, :logs, :start, :prepare, :stop, :restart, :reset, :reset_stop ]

  def index
    @labs = Lab.includes(:lab_targets).order(:name)
    @repository_entries = Labs::Repository.new.available
  end

  def load_repository
    result = Labs::Repository.new.load_all
    notice = "Repository definitions: #{result.created} created, #{result.updated} updated."
    redirect_to labs_path, notice: notice, alert: result.errors.join(" | ").presence
  rescue ArgumentError => e
    redirect_to labs_path, alert: "Could not load repository definitions: #{e.message}"
  end

  def show
    @target_health = @lab.lab_targets.index_with { |target| Labs::TargetHealth.call(target) }
    @vulnerable_target = @lab.lab_targets.find_by(purpose: "vulnerable")
    @patched_target = @lab.lab_targets.find_by(purpose: "patched")
    @console_command = ENV.fetch("MEGASPLOIT_CONSOLE_COMMAND", "msfconsole")
    @containers = Labs::Compose.new(@lab).containers
  rescue Labs::Compose::Error, ArgumentError => e
    @containers = []
    @error = e.message
  end

  def new
    @lab = Lab.new(compose_files_text: "docker-compose.yml")
  end

  def create
    @lab = Lab.new(lab_params)

    if @lab.save
      redirect_to @lab, notice: "Lab saved. Add its vulnerable and patched targets before running module checks."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @lab.update(lab_params)
      redirect_to @lab, notice: "Lab definition updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @lab.destroy!
    redirect_to labs_path, notice: "Lab removed from Megasploit. Its files and containers were not deleted."
  end

  def logs
    result = Labs::Compose.new(@lab).logs
    @output = result.output
    @error = "Docker Compose could not read logs" unless result.success
  rescue Labs::Compose::Error, ArgumentError => e
    @output = ""
    @error = e.message
  end

  def start
    queue_operation("start")
  end

  def prepare
    queue_operation("prepare")
  end

  def stop
    queue_operation("stop")
  end

  def restart
    queue_operation("restart")
  end

  def reset
    return redirect_to @lab, alert: "Type RESET to confirm container and volume replacement." unless params[:reset_confirmation] == "RESET"

    queue_operation("reset")
  end

  def reset_stop
    return redirect_to @lab, alert: "Type RESET to confirm container and volume replacement." unless params[:reset_confirmation] == "RESET"

    queue_operation("reset_stop")
  end

  private

  def set_lab
    @lab = Lab.find(params[:id])
  end

  def lab_params
    params.require(:lab).permit(:name, :description, :working_directory, :project_name, :compose_files_text, :services_text, :exploit_stop_services_text, :verification_module, :verification_action, :verification_options_text)
  end

  def queue_operation(operation)
    token = nil
    @lab.with_lock do
      unless @lab.operation_in_progress?
        token = SecureRandom.uuid
        @lab.update!(
          operation: operation,
          operation_state: "running",
          operation_token: token,
          operation_output: nil,
          operation_steps: [],
          operation_started_at: Time.current,
          operation_finished_at: nil
        )
      end
    end

    unless token
      redirect_to @lab, alert: "Another lab operation is already running."
      return
    end

    LabOperationJob.perform_later(@lab.id, token, operation)
    redirect_to @lab, notice: "Lab #{operation} queued."
  end
end
