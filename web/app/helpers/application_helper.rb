module ApplicationHelper
  def run_state_classes(state)
    case state
    when "completed"
      "border-emerald-400/20 bg-emerald-400/10 text-emerald-300"
    when "failed"
      "border-rose-400/20 bg-rose-400/10 text-rose-300"
    when "running", "dispatching"
      "border-sky-400/20 bg-sky-400/10 text-sky-300"
    when "unknown"
      "border-amber-400/20 bg-amber-400/10 text-amber-300"
    else
      "border-slate-400/20 bg-slate-400/10 text-slate-300"
    end
  end

  def lab_operation_classes(state)
    case state
    when "succeeded"
      "border-emerald-400/20 bg-emerald-400/10 text-emerald-300"
    when "failed"
      "border-rose-400/20 bg-rose-400/10 text-rose-300"
    when "running"
      "border-sky-400/20 bg-sky-400/10 text-sky-300"
    else
      "border-slate-400/20 bg-slate-400/10 text-slate-300"
    end
  end

  def lab_status_label(lab)
    return "Ready for verification" if lab.ready_for_verification?
    return "Clean & stopped" if lab.clean_and_stopped?
    return "#{lab.operation.humanize} · running" if lab.operation_in_progress?

    lab.operation_state
  end

  def lab_readiness_status(lab)
    if lab.ready_for_verification?
      {
        title: "READY FOR VERIFICATION",
        description: "Lab is running. All targets and callback checks passed. Continue with msfconsole below.",
        button: "Prepare again",
        classes: "border-emerald-400/40 bg-emerald-400/10"
      }
    elsif lab.operation_in_progress?
      current = lab.operation_steps.reverse.find { |step| step["state"] == "running" }
      passed = lab.operation_steps.count { |step| step["state"] == "succeeded" }
      {
        title: "PREPARING LAB",
        description: "#{current&.fetch("name", nil) || "Queued"} · #{passed}/#{Labs::Prepare::STEP_NAMES.size} checks passed. This page refreshes automatically.",
        classes: "border-sky-400/40 bg-sky-400/10"
      }
    elsif lab.operation_state == "failed"
      failed_step = lab.operation_steps.reverse.find { |step| step["state"] == "failed" }
      detail = failed_step&.fetch("detail", nil).presence || lab.operation_output.presence || "The operation failed."
      {
        title: "PREPARATION FAILED",
        description: "#{failed_step&.fetch("name", nil) || lab.operation.humanize}: #{detail}".truncate(800),
        button: "Try Prepare again",
        classes: "border-rose-400/40 bg-rose-400/10"
      }
    elsif lab.clean_and_stopped?
      {
        title: "CLEAN & STOPPED",
        description: "Clean containers and volumes were created, then every service was stopped. Prepare when you are ready to test.",
        button: "Prepare lab",
        classes: "border-white/20 bg-white/5"
      }
    elsif lab.operation == "stop" && lab.operation_state == "succeeded"
      {
        title: "LAB STOPPED",
        description: "Containers and their data are preserved. Prepare to start the lab and check its readiness.",
        button: "Prepare lab",
        classes: "border-white/20 bg-white/5"
      }
    else
      {
        title: "PREPARE REQUIRED",
        description: "Containers may be running, but the latest start or reset has not passed health and callback checks. Prepare to verify readiness.",
        button: "Prepare lab",
        classes: "border-amber-400/30 bg-amber-400/5"
      }
    end
  end

  def module_reference_url(reference)
    kind, value = reference
    return value if value.start_with?("http://", "https://")
    "https://nvd.nist.gov/vuln/detail/CVE-#{value}" if kind == "CVE"
  end

  def module_type_classes(type)
    case type
    when "exploit"
      "border-rose-400/20 bg-rose-400/10 text-rose-300"
    when "auxiliary"
      "border-sky-400/20 bg-sky-400/10 text-sky-300"
    when "post"
      "border-violet-400/20 bg-violet-400/10 text-violet-300"
    else
      "border-slate-400/20 bg-slate-400/10 text-slate-300"
    end
  end
end
