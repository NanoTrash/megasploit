require "rails_helper"
require "webmock/rspec"

RSpec.describe MsfRpc::Configuration do
  def with_environment(values)
    original = values.keys.index_with { |key| ENV[key] }
    ENV.update(values)
    yield
  ensure
    original.each do |key, value|
      value.nil? ? ENV.delete(key) : ENV[key] = value
    end
  end

  describe ".client" do
    it "prefers saved instance settings over environment settings" do
      MsfInstance.create!(
        name: "Saved instance",
        base_url: "http://127.0.0.1:8083/api/v1/json-rpc",
        api_token: "saved-token"
      )
      request = stub_request(:post, "http://127.0.0.1:8083/api/v1/json-rpc").with(
        headers: { "Authorization" => "Bearer saved-token" }
      ).to_return(
        status: 200,
        body: { jsonrpc: "2.0", id: "request-id", result: { version: "6.5.14" } }.to_json
      )

      with_environment("MSF_RPC_TOKEN" => "environment-token", "MSF_RPC_URL" => "http://127.0.0.1:9999/api/v1/json-rpc") do
        expect(described_class.client.version).to eq("6.5.14")
      end

      expect(request).to have_been_requested.once
    end

    it "retains the environment fallback" do
      request = stub_request(:post, "http://127.0.0.1:8083/api/v1/json-rpc").with(
        headers: { "Authorization" => "Bearer environment-token" }
      ).to_return(
        status: 200,
        body: { jsonrpc: "2.0", id: "request-id", result: { version: "6.5.14" } }.to_json
      )

      with_environment("MSF_RPC_TOKEN" => "environment-token", "MSF_RPC_URL" => nil) do
        expect(described_class).to be_configured
        expect(described_class.client.version).to eq("6.5.14")
      end

      expect(request).to have_been_requested.once
    end
  end
end
