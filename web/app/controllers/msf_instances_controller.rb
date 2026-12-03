class MsfInstancesController < ApplicationController
  before_action :require_admin

  def show
    @instance = MsfInstance.current
    @environment_base_url = MsfRpc::Configuration.environment_base_url
    @environment_configured = MsfRpc::Configuration.environment_configured?
  end

  def new
    return redirect_to edit_msf_instance_path if MsfInstance.current

    @instance = MsfInstance.new(
      name: "Local Metasploit",
      base_url: MsfRpc::Configuration.environment_base_url,
      ca_file: ENV["MSF_RPC_CA_FILE"]
    )
  end

  def create
    @instance = MsfInstance.new(msf_instance_params)

    if @instance.save
      record_audit("msf_instance.created")
      redirect_to msf_instance_path, notice: "Metasploit instance configured."
    else
      render :new, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    @instance.errors.add(:base, "A Metasploit instance is already configured")
    render :new, status: :unprocessable_content
  end

  def edit
    @instance = MsfInstance.current
    redirect_to new_msf_instance_path unless @instance
  end

  def update
    @instance = MsfInstance.current
    return redirect_to new_msf_instance_path unless @instance

    attributes = msf_instance_params
    token_rotated = attributes[:api_token].present?
    attributes = attributes.except(:api_token) unless token_rotated

    if @instance.update(attributes)
      record_audit("msf_instance.updated", token_rotated: token_rotated)
      redirect_to msf_instance_path, notice: "Metasploit instance updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def msf_instance_params
    params.require(:msf_instance).permit(:name, :base_url, :api_token, :ca_file)
  end

  def record_audit(action, token_rotated: false)
    AuditEvent.create!(
      user: Current.user,
      auditable: @instance,
      action: action,
      metadata: {
        name: @instance.name,
        base_url: @instance.base_url,
        ca_file: @instance.ca_file,
        api_token_rotated: token_rotated ? true : nil
      }.compact
    )
  end
end
