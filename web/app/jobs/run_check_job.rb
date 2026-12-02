class RunCheckJob < ApplicationJob
  queue_as :default

  MAX_POLLS = 60
  POLL_INTERVAL = 0.5

  def perform(module_run_id)
    @run = ModuleRun.find(module_run_id)
    @client = MsfRpc::Configuration.client
    dispatch
    poll_result
  rescue MsfRpc::Error, ArgumentError, ActiveRecord::RecordInvalid => e
    record_failure(e.message)
  end

  private

  def dispatch
    @run.with_lock do
      next unless @run.state == "queued"

      @run.update!(state: "dispatching", started_at: Time.current)
      record_audit("module_run.dispatched")
    end
    return unless @run.state == "dispatching"

    response = @client.check_module(@run.module_type, @run.fullname, @run.check_options)
    raise MsfRpc::Error, "Metasploit did not return a job UUID" if response["uuid"].blank?

    @run.update!(state: "running", rpc_uuid: response["uuid"], rpc_job_id: response["job_id"])
  end

  def poll_result
    MAX_POLLS.times do
      stats = @client.running_stats
      if Array(stats["results"]).include?(@run.rpc_uuid)
        result = @client.module_results(@run.rpc_uuid)
        persist_result(result)
        acknowledge_result
        return
      end
      sleep POLL_INTERVAL
    end

    record_unknown("Timed out waiting for the Metasploit result")
  end

  def persist_result(result)
    case result["status"]
    when "completed"
      @run.update!(state: "completed", result: result, finished_at: Time.current)
      record_audit("module_run.completed")
    when "errored"
      @run.update!(state: "failed", result: result, error: result["error"].to_s.truncate(1000), finished_at: Time.current)
      record_audit("module_run.failed")
    else
      @run.update!(state: "unknown", result: result, error: "Unexpected Metasploit result status: #{result['status']}")
      record_audit("module_run.unknown")
    end
  end

  def acknowledge_result
    @client.acknowledge(@run.rpc_uuid)
  rescue MsfRpc::Error => e
    Rails.logger.warn("Could not acknowledge #{@run.rpc_uuid}: #{e.message}")
  end

  def record_failure(message)
    state = @run.rpc_uuid.present? ? "unknown" : "failed"
    @run.update!(state: state, error: message.to_s.truncate(1000), finished_at: state == "failed" ? Time.current : nil)
    record_audit("module_run.#{state}", error: message)
  end

  def record_unknown(message)
    @run.update!(state: "unknown", error: message)
    record_audit("module_run.unknown", error: message)
  end

  def record_audit(action, error: nil)
    AuditEvent.create!(
      user: @run.user,
      auditable: @run,
      action: action,
      metadata: {
        fullname: @run.fullname,
        rhosts: @run.rhosts,
        rport: @run.rport,
        rpc_uuid: @run.rpc_uuid,
        error: error
      }.compact
    )
  end
end
