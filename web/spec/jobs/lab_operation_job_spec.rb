require "rails_helper"
require "fileutils"

RSpec.describe LabOperationJob do
  let(:compose) { instance_double(Labs::Compose) }

  before do
    @root = Dir.mktmpdir("lab-job", Rails.root.join("tmp"))
    @directory = File.join(@root, "breeze")
    FileUtils.mkdir_p(@directory)
    File.write(File.join(@directory, "docker-compose.yml"), "services: {}\n")
    allow(Labs::PathPolicy).to receive(:root).and_return(File.realpath(@root))
    @lab = Lab.create!(name: "Breeze", working_directory: @directory)
    @lab.update!(operation: "start", operation_state: "running", operation_token: "current-token")
    allow(Labs::Compose).to receive(:new).and_return(compose)
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  it "stores successful Compose output" do
    allow(compose).to receive(:start).and_return(Labs::Compose::Result.new(output: "Containers started", success: true))

    described_class.perform_now(@lab.id, "current-token", "start")

    expect(@lab.reload.operation_state).to eq("succeeded")
    expect(@lab.operation_output).to eq("Containers started")
    expect(@lab.operation_finished_at).to be_present
  end

  it "records a failed Compose operation without retrying" do
    allow(compose).to receive(:start).and_return(Labs::Compose::Result.new(output: "Port is already allocated", success: false))

    described_class.perform_now(@lab.id, "current-token", "start")

    expect(@lab.reload.operation_state).to eq("failed")
    expect(@lab.operation_output).to eq("Port is already allocated")
  end

  it "persists preparation steps as they complete" do
    service = instance_double(Labs::Prepare)
    allow(Labs::Prepare).to receive(:new).with(@lab).and_return(service)
    steps = [ { "name" => "Compose services", "state" => "succeeded", "detail" => "started" } ]
    allow(service).to receive(:call).and_yield(steps).and_return(Labs::Compose::Result.new(output: "Ready for verification", success: true))
    @lab.update!(operation: "prepare")

    described_class.perform_now(@lab.id, "current-token", "prepare")

    expect(@lab.reload.operation_state).to eq("succeeded")
    expect(@lab.operation_steps).to eq(steps)
    expect(@lab.operation_output).to eq("Ready for verification")
  end

  it "does not let a stale job overwrite a newer operation" do
    allow(compose).to receive(:start)
    described_class.perform_now(@lab.id, "stale-token", "start")

    expect(compose).not_to have_received(:start)
    expect(@lab.reload.operation_state).to eq("running")
  end
end
