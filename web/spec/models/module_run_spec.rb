require "rails_helper"

RSpec.describe ModuleRun do
  let(:user) do
    User.create!(email_address: "admin@example.test", password: "password", password_confirmation: "password", role: :admin)
  end
  let(:scope) do
    TargetScope.create!(name: "Local lab", creator: user, targets_text: "127.0.0.0/24", ports_text: "8081")
  end

  subject(:run) do
    described_class.new(
      user: user,
      target_scope: scope,
      module_type: "exploit",
      fullname: "unix/webapp/wp_breeze_gravatar_upload",
      rhosts: "127.0.0.1",
      rport: 8081
    )
  end

  it "accepts a run inside the enabled scope" do
    expect(run).to be_valid
    expect(run.state).to eq("queued")
    expect(run.idempotency_key).to be_present
    expect(run.check_options).to eq("RHOSTS" => "127.0.0.1", "RPORT" => "8081")
  end

  it "rejects a target outside the scope" do
    run.rhosts = "192.0.2.1"

    expect(run).not_to be_valid
    expect(run.errors[:rhosts]).to be_present
  end

  it "rejects a port outside the scope" do
    run.rport = 9999

    expect(run).not_to be_valid
  end

  it "rejects an unsupported module type" do
    run.module_type = "payload"

    expect(run).not_to be_valid
  end

  it "requires a saved lab target and payload for exploit execution" do
    run.action = "exploit"

    expect(run).not_to be_valid
    expect(run.errors[:lab_target]).to include("is required for exploit execution")
    expect(run.errors[:payload]).to include("can't be blank")
  end

  it "always takes host, port, and scope from the selected lab target" do
    target = LabTarget.new(
      lab: Lab.new(name: "Breeze"),
      name: "Vulnerable",
      host: "127.0.0.1",
      port: 8081,
      target_scope: scope
    )
    run.assign_attributes(
      action: "exploit",
      lab_target: target,
      payload: "php/meterpreter/reverse_tcp",
      rhosts: "192.0.2.1",
      rport: 9999,
      module_options: { "POSTID" => "1" }
    )

    expect(run).to be_valid
    expect(run.rhosts).to eq("127.0.0.1")
    expect(run.rport).to eq(8081)
    expect(run.target_scope).to eq(scope)
    expect(run.rpc_options).to include("RHOSTS" => "127.0.0.1", "RPORT" => "8081", "PAYLOAD" => "php/meterpreter/reverse_tcp")
  end

  it "rejects module options outside the fixed allowlist" do
    run.module_options = { "HttpPassword" => "secret" }

    expect(run).not_to be_valid
    expect(run.errors[:module_options].join).to match(/unsupported option/)
  end

  it "rejects a public callback address" do
    run.module_options = { "LHOST" => "192.0.2.1" }

    expect(run).not_to be_valid
    expect(run.errors[:module_options].join).to match(/local\/private IP/)
  end
end
