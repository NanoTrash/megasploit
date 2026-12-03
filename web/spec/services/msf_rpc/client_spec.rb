require "rails_helper"
require "webmock/rspec"

RSpec.describe MsfRpc::Client do
  subject(:client) { described_class.new(base_url: base_url, token: "secret-token") }

  let(:base_url) { "http://127.0.0.1:8083/api/v1/json-rpc" }

  describe "#search_modules" do
    it "sends authenticated JSON-RPC and maps module entries" do
      request = stub_request(:post, base_url).with(
        headers: {
          "Authorization" => "Bearer secret-token",
          "Content-Type" => "application/json"
        }
      ).to_return(
        status: 200,
        body: {
          jsonrpc: "2.0",
          id: "request-id",
          result: [
            {
              type: "exploit",
              name: "Breeze Upload",
              fullname: "exploit/unix/webapp/wp_breeze_gravatar_upload",
              rank: "excellent",
              disclosuredate: "2026-04-22"
            }
          ]
        }.to_json
      )

      entries = client.search_modules("breeze")

      expect(request).to have_been_requested
      expect(entries.map(&:fullname)).to eq([ "exploit/unix/webapp/wp_breeze_gravatar_upload" ])
      expect(entries.first.rank).to eq("excellent")
    end
  end

  describe "#version" do
    it "returns the framework version" do
      stub_request(:post, base_url).to_return(
        status: 200,
        body: { jsonrpc: "2.0", id: "request-id", result: { version: "6.5.14" } }.to_json
      )

      expect(client.version).to eq("6.5.14")
    end
  end

  describe "#execute_module" do
    it "sends only the selected module, target, and normalized options" do
      request = stub_request(:post, base_url).with { |request|
        payload = JSON.parse(request.body)
        payload["method"] == "module.execute" &&
          payload["params"] == [ "exploit", "exploit/unix/webapp/wp_breeze_gravatar_upload", { "RHOSTS" => "127.0.0.1", "RPORT" => "8081", "PAYLOAD" => "php/meterpreter/reverse_tcp" } ]
      }.to_return(
        status: 200,
        body: { jsonrpc: "2.0", id: "request-id", result: { job_id: 3, uuid: "exploit-uuid" } }.to_json
      )

      result = client.execute_module(
        "exploit",
        "exploit/unix/webapp/wp_breeze_gravatar_upload",
        "RHOSTS" => "127.0.0.1",
        "RPORT" => "8081",
        "PAYLOAD" => "php/meterpreter/reverse_tcp"
      )

      expect(result["uuid"]).to eq("exploit-uuid")
      expect(request).to have_been_requested.once
    end
  end

  describe "#compatible_payloads" do
    it "returns the payload names supported by the selected exploit" do
      stub_request(:post, base_url).to_return(
        status: 200,
        body: { jsonrpc: "2.0", id: "request-id", result: { payloads: [ "php/meterpreter/reverse_tcp" ] } }.to_json
      )

      expect(client.compatible_payloads("exploit/unix/webapp/wp_breeze_gravatar_upload")).to eq([ "php/meterpreter/reverse_tcp" ])
    end
  end

  describe "configuration" do
    it "rejects plain HTTP outside loopback" do
      expect {
        described_class.new(base_url: "http://192.0.2.1:8083/api/v1/json-rpc", token: "secret-token")
      }.to raise_error(ArgumentError, /loopback/)
    end

    it "rejects URLs containing credentials" do
      expect {
        described_class.new(base_url: "http://operator:secret@127.0.0.1:8083/api/v1/json-rpc", token: "secret-token")
      }.to raise_error(ArgumentError, /without credentials/)
    end

    it "requires a token" do
      expect {
        described_class.new(base_url: base_url, token: "")
      }.to raise_error(ArgumentError, /MSF_RPC_TOKEN/)
    end
  end

  describe "failures" do
    it "raises Unavailable for invalid JSON" do
      stub_request(:post, base_url).to_return(status: 200, body: "not-json")

      expect { client.version }.to raise_error(MsfRpc::Unavailable, /invalid JSON/)
    end

    it "raises Error for RPC errors" do
      stub_request(:post, base_url).to_return(
        status: 200,
        body: { jsonrpc: "2.0", id: "request-id", error: { message: "Unknown method" } }.to_json
      )

      expect { client.version }.to raise_error(MsfRpc::Error, /Unknown method/)
    end
  end
end
