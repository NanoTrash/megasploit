require "rails_helper"

RSpec.describe RunCheckJob do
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
      fullname: "unix/webapp/wp_breeze_gravatar_upload",
      rhosts: "127.0.0.1",
      rport: 8081
    )
  end

  before do
    allow(MsfRpc::Configuration).to receive(:client).and_return(client)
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
    stub_const("RunCheckJob::MAX_POLLS", 1)
    stub_const("RunCheckJob::POLL_INTERVAL", 0)
    allow(client).to receive(:check_module).and_return({ "job_id" => 7, "uuid" => "run-uuid" })
    allow(client).to receive(:running_stats).and_return({ "results" => [] })
    allow(client).to receive(:acknowledge)

    expect {
      described_class.perform_now(run.id)
    }.to change { run.reload.state }.from("queued").to("unknown")

    expect(run.error).to include("Timed out")
    expect(client).not_to have_received(:acknowledge)
  end
end
