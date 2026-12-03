require "rails_helper"
require "fileutils"

RSpec.describe DeveloperModules::Catalog do
  before do
    @root = Dir.mktmpdir("developer-modules", Rails.root.join("tmp"))
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  def add_module(relative_path)
    path = File.join(@root, relative_path)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, "# local module\n")
  end

  it "loads canonical module names from the independent directory" do
    add_module("exploits/linux/http/fuxa_heartbeat_auth_bypass_rce.rb")
    add_module("auxiliary/scanner/http/example_scanner.rb")

    entries = described_class.new(@root).entries

    expect(entries.map(&:fullname)).to eq([
      "auxiliary/scanner/http/example_scanner",
      "exploit/linux/http/fuxa_heartbeat_auth_bypass_rce"
    ])
    expect(entries.last.name).to eq("Fuxa heartbeat auth bypass rce")
  end

  it "uses the tracked repository module library by default" do
    previous = ENV.delete("MEGASPLOIT_MODULES_ROOT")

    expect(described_class.new.instance_variable_get(:@root)).to eq(Rails.root.parent.join("modules").expand_path)
  ensure
    ENV["MEGASPLOIT_MODULES_ROOT"] = previous if previous
  end

  it "returns no entries when the library does not exist" do
    expect(described_class.new(File.join(@root, "missing")).entries).to eq([])
  end

  it "filters local entries and enriches them with RPC metadata" do
    add_module("exploits/linux/http/fuxa_heartbeat_auth_bypass_rce.rb")
    catalog = described_class.new(@root)
    entries = catalog.entries
    remote = MsfRpc::ModuleEntry.new(
      type: "exploit",
      name: "FUXA Heartbeat Authentication Bypass RCE",
      fullname: entries.first.fullname,
      rank: "excellent",
      disclosure_date: "2026-02-05"
    )

    enriched = catalog.select(entries, query: "fuxa", metadata: [ remote ])

    expect(enriched.first.name).to eq("FUXA Heartbeat Authentication Bypass RCE")
    expect(enriched.first.rank).to eq("excellent")
    expect(catalog.select(entries, query: "missing", metadata: [])).to eq([])
  end
end
