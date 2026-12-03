class ModulesController < ApplicationController
  RESULT_LIMIT = 50

  def index
    @lab_target = LabTarget.includes(:lab).find_by(id: params[:lab_target_id]) if params[:lab_target_id].present?
    @query = params[:q].to_s
    @modules = []
    @total = 0

    unless MsfRpc::Configuration.configured?
      @error = "Configure the Metasploit instance to load the module catalog."
      return
    end

    results = MsfRpc::Configuration.client.search_modules(@query)
    @total = results.size
    @modules = results.first(RESULT_LIMIT)
  rescue MsfRpc::Error, ArgumentError => e
    @error = e.message
  end

  def show
    @lab_target = LabTarget.includes(:lab).find_by(id: params[:lab_target_id]) if params[:lab_target_id].present?
    unless MsfRpc::Configuration.configured?
      @error = "Configure the Metasploit instance to inspect the module."
      return
    end

    @module = MsfRpc::Configuration.client.module_info(params[:type], params[:fullname])
    options = @module.fetch("options", {})
    @basic_options = options.reject { |_, option| option["advanced"] }.sort_by { |name, _| name }
    @advanced_options = options.select { |_, option| option["advanced"] }.sort_by { |name, _| name }
  rescue MsfRpc::Error, ArgumentError => e
    @error = e.message
  end
end
