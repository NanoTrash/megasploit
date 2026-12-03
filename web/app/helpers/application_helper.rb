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
