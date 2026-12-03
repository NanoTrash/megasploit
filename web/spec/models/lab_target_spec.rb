require "rails_helper"

RSpec.describe LabTarget do
  def build_target(attributes = {})
    described_class.new({
      lab: Lab.new(name: "Lab"),
      name: "Vulnerable",
      host: "127.0.0.1",
      port: 8081,
      scheme: "http",
      purpose: "vulnerable",
      health_path: "/"
    }.merge(attributes))
  end

  it "accepts a loopback target" do
    expect(build_target).to be_valid
  end

  it "rejects hostnames to avoid resolving to an external target" do
    target = build_target(host: "localhost")

    expect(target).not_to be_valid
    expect(target.errors[:host]).to include("must be an IP address, not a hostname")
  end

  it "rejects a public IP address" do
    target = build_target(host: "192.0.2.1")

    expect(target).not_to be_valid
    expect(target.errors[:host].join).to match(/loopback, private, or link-local/)
  end

  it "accepts a private lab network address" do
    expect(build_target(host: "192.168.56.10")).to be_valid
  end

  it "formats an IPv6 loopback endpoint with brackets" do
    target = build_target(host: "::1", port: 8443, scheme: "https")

    expect(target).to be_valid
    expect(target.endpoint).to eq("https://[::1]:8443")
  end

  it "rejects control characters in the health path" do
    target = build_target(health_path: "/health\r\nX-Test: value")

    expect(target).not_to be_valid
  end

  it "accepts a valid Compose service and rejects shell syntax" do
    expect(build_target(compose_service: "vulnerable-1")).to be_valid
    expect(build_target(compose_service: "vulnerable;id")).not_to be_valid
  end
end
