class RunModuleJob < ApplicationJob
  queue_as :default

  MAX_POLLS = 120
  POLL_INTERVAL = 0.5
  RESULT_READ_ATTEMPTS = 20

  def perform(module_run_id)
    @run = ModuleRun.find(module_run_id)
    @client = MsfRpc::Configuration.client
    @initial_session_ids = @client.sessions.keys if @run.exploit?
    prepare_lab if @run.exploit?
    dispatch
    poll_result
  rescue MsfRpc::Error, Labs::Compose::Error, ArgumentError, ActiveRecord::RecordInvalid => e
    record_failure(e.message)
  ensure
    close_session_after_failure if @run&.session_id.present? && !@run.session_closed
  end

  private

  def prepare_lab
    services = @run.lab_target.lab.exploit_stop_services
    return if services.empty?

    result = Labs::Compose.new(@run.lab_target.lab).stop_services(services)
    raise MsfRpc::Error, "Could not stop lab helper services: #{result.output.to_s.truncate(1000)}" unless result.success
  end

  def dispatch
    @run.with_lock do
      next unless @run.state == "queued"

      @run.update!(state: "dispatching", started_at: Time.current)
      record_audit("module_run.dispatched")
    end
    return unless @run.state == "dispatching"

    response = if @run.exploit?
      @client.execute_module(@run.module_type, @run.fullname, @run.rpc_options)
    else
      @client.check_module(@run.module_type, @run.fullname, @run.check_options)
    end
    raise MsfRpc::Error, "Metasploit did not return a job UUID" if response["uuid"].blank?

    @run.update!(state: "running", rpc_uuid: response["uuid"], rpc_job_id: response["job_id"])
  end

  def poll_result
    MAX_POLLS.times do
      stats = @client.running_stats
      if Array(stats["results"]).include?(@run.rpc_uuid)
        result = read_result
        persist_result(result)
        acknowledge_result
        return
      end
      sleep POLL_INTERVAL
    end

    record_unknown("Timed out waiting for the Metasploit result")
  end

  def read_result
    last_error = nil
    RESULT_READ_ATTEMPTS.times do
      return @client.module_results(@run.rpc_uuid)
    rescue MsfRpc::Error => e
      last_error = e
      sleep POLL_INTERVAL
    end
    raise last_error
  end

  def persist_result(result)
    case result["status"]
    when "completed"
      @run.exploit? ? persist_exploit_result(result) : persist_check_result(result, "completed")
    when "errored"
      @run.update!(state: "failed", result: result, error: result["error"].to_s.truncate(1000), finished_at: Time.current)
      record_audit("module_run.failed")
    else
      @run.update!(state: "unknown", result: result, error: "Unexpected Metasploit result status: #{result['status']}")
      record_audit("module_run.unknown")
    end
  end

  def persist_check_result(result, state)
    @run.update!(state: state, result: result, finished_at: Time.current)
    record_audit("module_run.#{state}")
  end

  def persist_exploit_result(result)
    session = find_session(result)
    unless session
      @run.update!(state: "failed", result: result, error: "Exploit completed without a new session", finished_at: Time.current)
      record_audit("module_run.failed")
      return
    end

    @run.update!(
      state: "completed",
      result: result,
      session_id: session.first,
      session_info: session.last,
      finished_at: Time.current
    )
    record_audit("module_run.completed")
    close_session
  end

  def find_session(result)
    sessions = @client.sessions
    message = result["result"].to_s
    session_id = message.match(/session\s+(\d+)\s+opened/i)&.captures&.first
    return [ session_id, sessions[session_id] ] if session_id && sessions[session_id]

    new_sessions = sessions.reject { |id, _| @initial_session_ids.include?(id) }
    new_sessions.find { |_, info| info["via_exploit"] == @run.fullname }
  end

  def close_session
    @client.stop_session(@run.session_id)
    @run.update!(session_closed: true)
    record_audit("module_run.session_closed")
  end

  def close_session_after_failure
    close_session
  rescue MsfRpc::Error, ActiveRecord::RecordInvalid => e
    Rails.logger.warn("Could not close session #{@run.session_id}: #{e.message}")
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
    capture_session_after_timeout if @run.exploit? && @run.session_id.nil?
    @run.update!(state: "unknown", error: message)
    record_audit("module_run.unknown", error: message)
  end

  def capture_session_after_timeout
    session = find_session({})
    @run.update!(session_id: session.first, session_info: session.last) if session
  end

  def record_audit(action, error: nil)
    AuditEvent.create!(
      user: @run.user,
      auditable: @run,
      action: action,
      metadata: {
        action: @run.action,
        fullname: @run.fullname,
        rhosts: @run.rhosts,
        rport: @run.rport,
        rpc_uuid: @run.rpc_uuid,
        session_id: @run.session_id,
        error: error
      }.compact
    )
  end
end
