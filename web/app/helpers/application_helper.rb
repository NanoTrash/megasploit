module ApplicationHelper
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
