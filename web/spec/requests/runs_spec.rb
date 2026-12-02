require "rails_helper"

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
        fullname: "unix/webapp/wp_breeze_gravatar_upload",
        rhosts: "127.0.0.1",
        rport: 8081,
        target_scope_id: scope.id,
        idempotency_key: SecureRandom.uuid
      },
      confirmation: "1"
    }
  end

  before do
    post session_path, params: { email_address: user.email_address, password: "password" }
    allow(MsfRpc::Configuration).to receive(:configured?).and_return(true)
    allow(MsfRpc::Configuration).to receive(:client).and_return(client)
    allow(client).to receive(:module_info).and_return(
      {
        "type" => "exploit",
        "fullname" => "unix/webapp/wp_breeze_gravatar_upload",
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
end
