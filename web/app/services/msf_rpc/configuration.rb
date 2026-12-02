module MsfRpc
  class Configuration
    def self.configured?
      ENV["MSF_RPC_TOKEN"].present?
    end

    def self.client
      Client.new(
        base_url: ENV.fetch("MSF_RPC_URL", "http://127.0.0.1:8083/api/v1/json-rpc"),
        token: ENV["MSF_RPC_TOKEN"],
        ca_file: ENV["MSF_RPC_CA_FILE"]
      )
    end
  end
end
