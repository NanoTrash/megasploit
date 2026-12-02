module MsfRpc
  class Overview
    Result = Data.define(
      :online,
      :version,
      :workspace_count,
      :job_count,
      :session_count,
      :recent_modules,
      :error
    )

    def initialize(client)
      @client = client
    end

    def call
      Result.new(
        online: true,
        version: @client.version,
        workspace_count: @client.workspaces.size,
        job_count: @client.jobs.size,
        session_count: @client.sessions.size,
        recent_modules: @client.search_modules.first(6),
        error: nil
      )
    rescue Error => e
      Result.new(
        online: false,
        version: nil,
        workspace_count: nil,
        job_count: nil,
        session_count: nil,
        recent_modules: [],
        error: e.message
      )
    end
  end
end
