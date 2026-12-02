require "rails_helper"

RSpec.describe TargetScope do
  let(:user) do
    User.create!(email_address: "admin@example.test", password: "password", password_confirmation: "password", role: :admin)
  end

  subject(:scope) do
    described_class.new(
      name: "Local lab",
      creator: user,
      targets_text: "127.0.0.0/24 192.0.2.0/24",
      ports_text: "8081,8082",
      enabled: true
    )
  end

  it "allows only hosts and ports inside the scope" do
    expect(scope).to be_valid
    expect(scope.allows?("127.0.0.1", 8081)).to be(true)
    expect(scope.allows?("192.0.2.10", 8082)).to be(true)
    expect(scope.allows?("198.51.100.1", 8081)).to be(false)
    expect(scope.allows?("127.0.0.1", 9999)).to be(false)
  end

  it "rejects hostnames" do
    scope.targets_text = "localhost"

    expect(scope).not_to be_valid
    expect(scope.errors[:targets_text]).to be_present
  end

  it "rejects invalid ports" do
    scope.ports_text = "70000"

    expect(scope).not_to be_valid
  end

  it "does not allow a disabled scope" do
    scope.enabled = false

    expect(scope.allows?("127.0.0.1", 8081)).to be(false)
  end
end
