module MsfRpc
  class Configuration
    DEFAULT_BASE_URL = "http://127.0.0.1:8083/api/v1/json-rpc".freeze

    def self.configured?
      MsfInstance.current.present? || environment_configured?
    end

    def self.environment_configured?
      ENV["MSF_RPC_TOKEN"].present?
    end

    def self.environment_base_url
      ENV.fetch("MSF_RPC_URL", DEFAULT_BASE_URL)
    end

    def self.client
      instance = MsfInstance.current
      return Client.new(base_url: instance.base_url, token: instance.api_token, ca_file: instance.ca_file) if instance

      Client.new(
        base_url: environment_base_url,
        token: ENV["MSF_RPC_TOKEN"],
        ca_file: ENV["MSF_RPC_CA_FILE"]
      )
    end
  end
end
