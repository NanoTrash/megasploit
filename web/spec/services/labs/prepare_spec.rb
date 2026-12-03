require "rails_helper"
require "fileutils"

RSpec.describe Labs::Prepare do
  let(:compose) { instance_double(Labs::Compose) }
  let(:preflight) { instance_double(Labs::CallbackPreflight) }

  before do
    @root = Dir.mktmpdir("prepare-lab", Rails.root.join("tmp"))
    File.write(File.join(@root, "docker-compose.yml"), "services: {}\n")
    allow(Labs::PathPolicy).to receive(:root).and_return(File.realpath(@root))
    @lab = Lab.create!(name: "Prepare lab", working_directory: @root)
    @lab.lab_targets.create!(name: "Vulnerable", host: "127.0.0.1", port: 18_811, purpose: "vulnerable")
    @lab.lab_targets.create!(name: "Patched", host: "127.0.0.1", port: 18_812, purpose: "patched")
    allow(preflight).to receive(:listener_ports).and_return(result("ports free"))
    allow(preflight).to receive(:container_callback).and_return(result("callback reachable"))
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  def result(output, success: true)
    Labs::Compose::Result.new(output: output, success: success)
  end

  def prepare(timeout: 0)
    described_class.new(@lab, compose: compose, callback_preflight: preflight, health_timeout: timeout)
  end

  it "marks the lab ready only after all preparation checks" do
    allow(compose).to receive(:start).and_return(result("started"))
    allow(Labs::TargetHealth).to receive(:call).and_return(Labs::TargetHealth::Result.new(state: "reachable", detail: "HTTP 200"))
    allow(preflight).to receive(:listener_ports).and_return(result("ports free"))
    allow(preflight).to receive(:container_callback).and_return(result("callback reachable"))
    published = []

    response = prepare.call { |steps| published << steps }

    expect(response.success).to be(true)
    expect(response.output).to include("Ready for verification")
    expect(published.last.map { |step| step["name"] }).to eq([ "Compose services", "Target health", "Listener ports", "Container callback" ])
    expect(published.last.map { |step| step["state"] }).to all(eq("succeeded"))
  end

  it "stops when containers cannot start" do
    allow(compose).to receive(:start).and_return(result("compose failed", success: false))

    response = prepare.call

    expect(response.success).to be(false)
    expect(preflight).not_to have_received(:listener_ports)
  end

  it "stops when targets do not become healthy" do
    allow(compose).to receive(:start).and_return(result("started"))
    allow(Labs::TargetHealth).to receive(:call).and_return(Labs::TargetHealth::Result.new(state: "unreachable", detail: "Connection refused"))

    response = prepare.call

    expect(response.success).to be(false)
    expect(response.output).to include("Target health: failed", "Connection refused")
    expect(preflight).not_to have_received(:listener_ports)
  end

  it "does not probe the container when a listener port is occupied" do
    allow(compose).to receive(:start).and_return(result("started"))
    allow(Labs::TargetHealth).to receive(:call).and_return(Labs::TargetHealth::Result.new(state: "reachable", detail: "HTTP 200"))
    allow(preflight).to receive(:listener_ports).and_return(result("port occupied", success: false))

    response = prepare.call

    expect(response.success).to be(false)
    expect(response.output).to include("Listener ports: failed", "port occupied")
    expect(preflight).not_to have_received(:container_callback)
  end
end
