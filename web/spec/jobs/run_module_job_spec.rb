require "rails_helper"
require "fileutils"

RSpec.describe RunModuleJob do
  let(:client) { instance_double(MsfRpc::Client) }
  let(:user) do
    User.create!(email_address: "operator@example.test", password: "password", password_confirmation: "password", role: :operator)
  end
  let(:scope) do
    TargetScope.create!(name: "Local lab", creator: user, targets_text: "127.0.0.0/24", ports_text: "8081")
  end
  let(:run) do
    ModuleRun.create!(
      user: user,
      target_scope: scope,
      module_type: "exploit",
      fullname: "exploit/unix/webapp/wp_breeze_gravatar_upload",
      rhosts: "127.0.0.1",
      rport: 8081
    )
  end

  before do
    @root = Dir.mktmpdir("module-job", Rails.root.join("tmp"))
    @directory = File.join(@root, "breeze")
    FileUtils.mkdir_p(@directory)
    File.write(File.join(@directory, "docker-compose.yml"), "services: {}\n")
    allow(Labs::PathPolicy).to receive(:root).and_return(File.realpath(@root))
    allow(MsfRpc::Configuration).to receive(:client).and_return(client)
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  def create_exploit_run
    lab = Lab.create!(name: "Breeze", working_directory: @directory, exploit_stop_services_text: "payload")
    target = lab.lab_targets.create!(name: "Vulnerable", host: "127.0.0.1", port: 8081, target_scope: scope)
    ModuleRun.create!(
      user: user,
      target_scope: scope,
      lab_target: target,
      action: "exploit",
      module_type: "exploit",
      fullname: "exploit/unix/webapp/wp_breeze_gravatar_upload",
      rhosts: "127.0.0.1",
      rport: 8081,
      payload: "php/meterpreter/reverse_tcp",
      module_options: { "POSTID" => "1", "LHOST" => "169.254.1.2" }
    )
  end

  it "persists a completed result before acknowledging it" do
    allow(client).to receive(:check_module).and_return({ "job_id" => 7, "uuid" => "run-uuid" })
    allow(client).to receive(:running_stats).and_return({ "results" => [ "run-uuid" ] })
    allow(client).to receive(:module_results).with("run-uuid").and_return(
      { "status" => "completed", "result" => { "code" => "vulnerable", "message" => "The target is vulnerable." } }
    )
    allow(client).to receive(:acknowledge).with("run-uuid")

    expect {
      described_class.perform_now(run.id)
    }.to change { run.reload.state }.from("queued").to("completed")

    expect(run.result.dig("result", "code")).to eq("vulnerable")
    expect(run.rpc_job_id).to eq(7)
    expect(client).to have_received(:acknowledge).with("run-uuid")
    expect(run.audit_events.map(&:action)).to include("module_run.dispatched", "module_run.completed")
  end

  it "records a dispatch failure without retrying the module" do
    allow(client).to receive(:check_module).and_raise(MsfRpc::Unavailable, "Connection refused")
    allow(client).to receive(:acknowledge)

    expect {
      described_class.perform_now(run.id)
    }.to change { run.reload.state }.from("queued").to("failed")

    expect(run.error).to eq("Connection refused")
    expect(client).not_to have_received(:acknowledge)
  end

  it "marks a timed out run unknown instead of retrying it" do
    stub_const("RunModuleJob::MAX_POLLS", 1)
    stub_const("RunModuleJob::POLL_INTERVAL", 0)
    allow(client).to receive(:check_module).and_return({ "job_id" => 7, "uuid" => "run-uuid" })
    allow(client).to receive(:running_stats).and_return({ "results" => [] })
    allow(client).to receive(:acknowledge)

    expect {
      described_class.perform_now(run.id)
    }.to change { run.reload.state }.from("queued").to("unknown")

    expect(run.error).to include("Timed out")
    expect(client).not_to have_received(:acknowledge)
  end

  it "retries a transient result-read failure within a bound" do
    stub_const("RunModuleJob::POLL_INTERVAL", 0)
    attempts = 0
    allow(client).to receive(:check_module).and_return({ "job_id" => 7, "uuid" => "run-uuid" })
    allow(client).to receive(:running_stats).and_return({ "results" => [ "run-uuid" ] })
    allow(client).to receive(:module_results) do
      attempts += 1
      raise MsfRpc::Error, "Temporary invalid response" if attempts == 1

      { "status" => "completed", "result" => { "code" => "appears" } }
    end
    allow(client).to receive(:acknowledge)

    described_class.perform_now(run.id)

    expect(run.reload.state).to eq("completed")
    expect(attempts).to eq(2)
  end

  it "stops helper services, stores session evidence, and closes the exploit session" do
    exploit_run = create_exploit_run
    lab = exploit_run.lab_target.lab
    compose = instance_double(Labs::Compose)
    allow(Labs::Compose).to receive(:new).with(lab).and_return(compose)
    allow(compose).to receive(:stop_services).with([ "payload" ]).and_return(Labs::Compose::Result.new(output: "payload stopped", success: true))
    session = {
      "type" => "meterpreter",
      "via_exploit" => exploit_run.fullname,
      "via_payload" => "payload/php/meterpreter/reverse_tcp",
      "session_host" => "127.0.0.1"
    }
    allow(client).to receive(:sessions).and_return({}, { "1" => session })
    allow(client).to receive(:execute_module).and_return({ "job_id" => 9, "uuid" => "exploit-uuid" })
    allow(client).to receive(:running_stats).and_return({ "results" => [ "exploit-uuid" ] })
    allow(client).to receive(:module_results).and_return({ "status" => "completed", "result" => "Meterpreter session 1 opened" })
    allow(client).to receive(:stop_session).with(1).and_return({ "result" => "success" })
    allow(client).to receive(:acknowledge).with("exploit-uuid")

    described_class.perform_now(exploit_run.id)

    expect(exploit_run.reload.state).to eq("completed")
    expect(exploit_run.session_id).to eq(1)
    expect(exploit_run.session_info["type"]).to eq("meterpreter")
    expect(exploit_run.session_closed).to be(true)
    expect(client).to have_received(:stop_session).with(1)
    expect(exploit_run.audit_events.map(&:action)).to include("module_run.completed", "module_run.session_closed")
  end

  it "does not report a session-based exploit as completed without a new session" do
    exploit_run = create_exploit_run
    compose = instance_double(Labs::Compose)
    allow(Labs::Compose).to receive(:new).and_return(compose)
    allow(compose).to receive(:stop_services).and_return(Labs::Compose::Result.new(output: "", success: true))
    allow(client).to receive(:sessions).and_return({})
    allow(client).to receive(:execute_module).and_return({ "job_id" => 9, "uuid" => "exploit-uuid" })
    allow(client).to receive(:running_stats).and_return({ "results" => [ "exploit-uuid" ] })
    allow(client).to receive(:module_results).and_return({ "status" => "completed", "result" => "Exploit completed, but no session was created" })
    allow(client).to receive(:acknowledge)

    described_class.perform_now(exploit_run.id)

    expect(exploit_run.reload.state).to eq("failed")
    expect(exploit_run.error).to eq("Exploit completed without a new session")
  end
end
