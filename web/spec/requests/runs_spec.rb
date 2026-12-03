require "rails_helper"
require "fileutils"

RSpec.describe "Runs" do
  let(:user) do
    User.create!(email_address: "operator@example.test", password: "password", password_confirmation: "password", role: :operator)
  end
  let!(:scope) do
    TargetScope.create!(name: "Local lab", creator: user, targets_text: "127.0.0.0/24", ports_text: "8081")
  end
  let(:client) { instance_double(MsfRpc::Client) }
  let(:run_params) do
    {
      module_run: {
        module_type: "exploit",
        fullname: "exploit/unix/webapp/wp_breeze_gravatar_upload",
        rhosts: "127.0.0.1",
        rport: 8081,
        target_scope_id: scope.id,
        idempotency_key: SecureRandom.uuid
      },
      confirmation: "1"
    }
  end

  before do
    @root = Dir.mktmpdir("run-request", Rails.root.join("tmp"))
    @directory = File.join(@root, "breeze")
    FileUtils.mkdir_p(@directory)
    File.write(File.join(@directory, "docker-compose.yml"), "services: {}\n")
    allow(Labs::PathPolicy).to receive(:root).and_return(File.realpath(@root))
    post session_path, params: { email_address: user.email_address, password: "password" }
    allow(MsfRpc::Configuration).to receive(:configured?).and_return(true)
    allow(MsfRpc::Configuration).to receive(:client).and_return(client)
    allow(client).to receive(:module_info).and_return(
      {
        "type" => "exploit",
        "fullname" => "exploit/unix/webapp/wp_breeze_gravatar_upload",
        "name" => "Breeze Upload",
        "check" => true,
        "default_options" => {}
      }
    )
    allow(client).to receive(:check_module).and_return({ "job_id" => 7, "uuid" => "run-uuid" })
    allow(client).to receive(:running_stats).and_return({ "results" => [ "run-uuid" ] })
    allow(client).to receive(:module_results).and_return(
      { "status" => "completed", "result" => { "code" => "vulnerable", "message" => "The target is vulnerable." } }
    )
    allow(client).to receive(:acknowledge)
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  def create_lab_target
    lab = Lab.create!(name: "Breeze lab", working_directory: @directory, exploit_stop_services_text: "payload")
    lab.lab_targets.create!(name: "Vulnerable", host: "127.0.0.1", port: 8081, target_scope: scope)
  end

  it "creates and completes an authorized check with an audit trail" do
    perform_enqueued_jobs do
      expect {
        post runs_path, params: run_params
      }.to change(ModuleRun, :count).by(1)
    end

    run = ModuleRun.last
    expect(response).to redirect_to(run_path(run))
    expect(run.state).to eq("completed")
    expect(run.result.dig("result", "code")).to eq("vulnerable")
    expect(run.audit_events.map(&:action)).to include("module_run.created", "module_run.dispatched", "module_run.completed")

    get run_path(run)
    expect(response.body).to include("completed")
    expect(response.body).to include("vulnerable")
  end

  it "rejects an out-of-scope target without dispatching" do
    run_params[:module_run][:rhosts] = "192.0.2.1"

    expect {
      post runs_path, params: run_params
    }.not_to change(ModuleRun, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(client).not_to have_received(:check_module)
  end

  it "rejects an out-of-scope port" do
    run_params[:module_run][:rport] = 9999

    expect {
      post runs_path, params: run_params
    }.not_to change(ModuleRun, :count)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "requires explicit authorization confirmation" do
    run_params[:confirmation] = "0"

    expect {
      post runs_path, params: run_params
    }.not_to change(ModuleRun, :count)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "denies run creation to a viewer" do
    user.update!(role: :viewer)

    expect {
      post runs_path, params: run_params
    }.not_to change(ModuleRun, :count)

    expect(response).to redirect_to(root_path)
  end

  it "does not duplicate a run for a repeated idempotency key" do
    perform_enqueued_jobs do
      expect {
        2.times { post runs_path, params: run_params }
      }.to change(ModuleRun, :count).by(1)
    end

    expect(ModuleRun.last.state).to eq("completed")
  end

  it "normalizes a type-stripped fullname to the real RPC contract" do
    run_params[:module_run][:fullname] = "unix/webapp/wp_breeze_gravatar_upload"

    perform_enqueued_jobs do
      expect {
        post runs_path, params: run_params
      }.to change(ModuleRun, :count).by(1)
    end

    expect(ModuleRun.last.fullname).to eq("exploit/unix/webapp/wp_breeze_gravatar_upload")
    expect(ModuleRun.last.state).to eq("completed")
  end

  it "renders a string exploit result without treating it as check metadata" do
    target = create_lab_target
    run = ModuleRun.create!(
      user: user,
      target_scope: scope,
      lab_target: target,
      action: "exploit",
      module_type: "exploit",
      fullname: "exploit/unix/webapp/wp_breeze_gravatar_upload",
      payload: "php/meterpreter/reverse_tcp",
      state: "completed",
      result: { "status" => "completed", "result" => "Meterpreter session 1 opened" },
      session_id: 1,
      session_closed: true
    )

    get run_path(run)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Meterpreter session 1 opened")
    expect(response.body).to include("Session closed")
  end

  it "queues a lab-only exploit with a compatible payload and immutable target" do
    target = create_lab_target
    allow(client).to receive(:compatible_payloads).and_return([ "php/meterpreter/reverse_tcp" ])
    params = run_params.deep_dup
    params[:module_run].merge!(
      action: "exploit",
      lab_target_id: target.id,
      payload: "php/meterpreter/reverse_tcp",
      rhosts: "192.0.2.1",
      rport: 9999,
      module_options: {
        "POSTID" => "1",
        "LHOST" => "169.254.1.2",
        "LPORT" => "4444"
      }
    )

    expect {
      post runs_path, params: params
    }.to change(ModuleRun, :count).by(1).and have_enqueued_job(RunModuleJob)

    run = ModuleRun.last
    expect(run.action).to eq("exploit")
    expect(run.lab_target).to eq(target)
    expect(run.rhosts).to eq("127.0.0.1")
    expect(run.rport).to eq(8081)
    expect(run.payload).to eq("php/meterpreter/reverse_tcp")
    expect(response).to redirect_to(run_path(run))
  end
end
