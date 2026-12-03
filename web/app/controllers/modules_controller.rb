class ModulesController < ApplicationController
  RESULT_LIMIT = 50

  def index
    @lab_target = LabTarget.includes(:lab).find_by(id: params[:lab_target_id]) if params[:lab_target_id].present?
    @query = params[:q].to_s
    catalog = DeveloperModules::Catalog.new
    local_entries = catalog.entries
    local_fullnames = local_entries.map(&:fullname)
    @local_modules = catalog.select(local_entries, query: @query)
    @modules = []
    @total = @local_modules.size

    unless MsfRpc::Configuration.configured?
      @error = "Configure the Metasploit instance to load the framework module catalog. Your local modules remain available."
      return
    end

    results = MsfRpc::Configuration.client.search_modules(@query)
    result_fullnames = results.map(&:fullname)
    local_metadata = load_local_metadata(MsfRpc::Configuration.client, local_entries, results)
    @local_modules = catalog.select(local_entries, query: @query, metadata: local_metadata)
    @total = results.size + @local_modules.count { |entry| result_fullnames.exclude?(entry.fullname) }
    @modules = results.reject { |entry| local_fullnames.include?(entry.fullname) }.first(RESULT_LIMIT)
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

  private

  def load_local_metadata(client, entries, results)
    results_by_fullname = results.index_by(&:fullname)

    entries.filter_map do |entry|
      next results_by_fullname[entry.fullname] if results_by_fullname[entry.fullname]

      info = client.module_info(entry.type, entry.fullname.delete_prefix("#{entry.type}/"))
      MsfRpc::ModuleEntry.new(
        type: entry.type,
        name: info["name"],
        fullname: info["fullname"].presence || entry.fullname,
        rank: info["rank"],
        disclosure_date: info["disclosuredate"].presence || info["disclosure_date"]
      )
    rescue MsfRpc::Error, ArgumentError
      nil
    end
  end
end
