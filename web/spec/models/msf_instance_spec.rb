require "rails_helper"

RSpec.describe MsfInstance do
  subject(:instance) do
    described_class.new(
      name: "Local lab",
      base_url: "http://127.0.0.1:8083/api/v1/json-rpc",
      api_token: "secret-token"
    )
  end

  it "encrypts the API token at rest and decrypts it for the RPC client" do
    instance.save!

    ciphertext = described_class.connection.select_value("SELECT api_token FROM msf_instances WHERE id = #{instance.id}")
    expect(ciphertext).not_to include("secret-token")
    expect(instance.reload.api_token).to eq("secret-token")
  end

  it "requires a token" do
    instance.api_token = ""

    expect(instance).not_to be_valid
    expect(instance.errors[:api_token]).to include("can't be blank")
  end

  it "rejects unsafe RPC endpoints" do
    instance.base_url = "http://192.0.2.1:8083/api/v1/json-rpc"

    expect(instance).not_to be_valid
    expect(instance.errors[:base_url].join).to match(/loopback/)
  end

  it "allows HTTPS endpoints outside loopback" do
    instance.base_url = "https://metasploit.lab.internal:8443/api/v1/json-rpc"

    expect(instance).to be_valid
  end

  it "allows only one saved instance" do
    instance.save!

    duplicate = described_class.new(
      name: "Duplicate",
      base_url: "http://127.0.0.1:8084/api/v1/json-rpc",
      api_token: "another-token"
    )

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:singleton_key]).to include("has already been taken")
  end
end
