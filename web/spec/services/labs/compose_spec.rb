require "rails_helper"
require "fileutils"

RSpec.describe Labs::Compose do
  before do
    @root = Dir.mktmpdir("compose-service", Rails.root.join("tmp"))
    @directory = File.join(@root, "breeze")
    FileUtils.mkdir_p(@directory)
    File.write(File.join(@directory, "docker-compose.yml"), "services: {}\n")
    allow(Labs::PathPolicy).to receive(:root).and_return(File.realpath(@root))
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  def result(output, success: true)
    described_class::Result.new(output: output, success: success)
  end

  def compose
    lab = Lab.new(
      name: "Breeze",
      project_name: "breeze-test",
      working_directory: @directory,
      exploit_stop_services_text: "payload"
    )
    described_class.new(lab)
  end

  { start: [ "up", "-d" ], restart: [ "restart" ] }.each do |operation, command|
    it "stops exploit helper services after #{operation}" do
      service = compose
      allow(service).to receive(:execute).and_return(result("targets started"), result("payload stopped"))

      response = service.public_send(operation)

      expect(service).to have_received(:execute).with(command, timeout: operation == :start ? 180 : 90).ordered
      expect(service).to have_received(:execute).with([ "stop", "payload" ], timeout: 30).ordered
      expect(response.success).to be(true)
      expect(response.output).to include("targets started", "payload stopped")
    end
  end

  it "does not stop helpers when the targets could not start" do
    service = compose
    allow(service).to receive(:execute).and_return(result("start failed", success: false))

    response = service.start

    expect(service).to have_received(:execute).once
    expect(response.success).to be(false)
  end

  it "cleans and then stops the entire project" do
    service = compose
    allow(service).to receive(:execute).and_return(result("removed"), result("recreated"), result("payload stopped"), result("project stopped"))

    response = service.reset_stop

    expect(service).to have_received(:execute).with([ "down", "--volumes", "--remove-orphans" ], timeout: 120).ordered
    expect(service).to have_received(:execute).with([ "up", "-d" ], timeout: 180).ordered
    expect(service).to have_received(:execute).with([ "stop", "payload" ], timeout: 30).ordered
    expect(service).to have_received(:execute).with([ "stop" ], timeout: 90).ordered
    expect(response.success).to be(true)
    expect(response.output).to include("recreated", "project stopped")
  end

  it "leaves listener ports free after a clean reset" do
    service = compose
    allow(service).to receive(:execute).and_return(result("removed"), result("recreated"), result("payload stopped"))

    response = service.reset

    expect(service).to have_received(:execute).with([ "down", "--volumes", "--remove-orphans" ], timeout: 120).ordered
    expect(service).to have_received(:execute).with([ "up", "-d" ], timeout: 180).ordered
    expect(service).to have_received(:execute).with([ "stop", "payload" ], timeout: 30).ordered
    expect(response.success).to be(true)
  end
end
