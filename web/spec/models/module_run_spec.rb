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
end
