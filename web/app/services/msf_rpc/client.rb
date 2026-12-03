require "json"
require "net/http"
require "openssl"
require "securerandom"
require "timeout"
require "uri"

module MsfRpc
  class Error < StandardError; end
  class Unavailable < Error; end

  class Client
    DEFAULT_PATH = "/api/v1/json-rpc"
    LOOPBACK_HOSTS = %w[localhost 127.0.0.1 ::1 [::1]].freeze

    def self.parse_base_url(base_url)
      uri = URI.parse(base_url.to_s)
      unless uri.is_a?(URI::HTTP) && uri.host.present? && uri.userinfo.blank? && uri.query.blank? && uri.fragment.blank?
        raise ArgumentError, "RPC URL must be a valid HTTP(S) URL without credentials, query, or fragment"
      end

      if uri.scheme == "http" && LOOPBACK_HOSTS.exclude?(uri.host) && ENV["ALLOW_INSECURE_RPC"] != "1"
        raise ArgumentError, "Plain HTTP is allowed only for loopback Metasploit connections"
      end

      uri.path = DEFAULT_PATH if uri.path.blank? || uri.path == "/"
      uri
    rescue URI::InvalidURIError
      raise ArgumentError, "RPC URL must be a valid HTTP(S) URL without credentials, query, or fragment"
    end

    def initialize(base_url:, token:, open_timeout: 3, read_timeout: 10, ca_file: nil)
      @base_url = self.class.parse_base_url(base_url)
      @token = token.to_s
      @open_timeout = open_timeout
      @read_timeout = read_timeout
      @ca_file = ca_file
      validate_configuration!
    end

    def version
      call("core.version")["version"]
    end

    def search_modules(query = "")
      Array(call("module.search", [ query.to_s ])).map do |attributes|
        ModuleEntry.new(
          type: attributes["type"].to_s,
          name: attributes["name"].to_s,
          fullname: attributes["fullname"].to_s,
          rank: attributes["rank"].to_s,
          disclosure_date: attributes["disclosuredate"].to_s
        )
      end
    end

    def module_info(type, fullname)
      call("module.info", [ type.to_s, fullname.to_s ])
    end

    def check_module(type, fullname, options)
      call("module.check", [ type.to_s, fullname.to_s, options ])
    end

    def execute_module(type, fullname, options)
      call("module.execute", [ type.to_s, fullname.to_s, options ])
    end

    def compatible_payloads(fullname)
      Array(call("module.compatible_payloads", [ fullname.to_s ])["payloads"])
    end

    def running_stats
      call("module.running_stats")
    end

    def module_results(uuid)
      call("module.results", [ uuid.to_s ])
    end

    def acknowledge(uuid)
      call("module.ack", [ uuid.to_s ])
    end

    def workspaces
      Array(call("db.workspaces")["workspaces"])
    end

    def jobs
      call("job.list") || {}
    end

    def sessions
      call("session.list") || {}
    end

    def stop_session(session_id)
      call("session.stop", [ session_id.to_s ])
    end

    private

    def validate_configuration!
      raise ArgumentError, "MSF_RPC_TOKEN is required" if @token.empty?
    end

    def call(method, params = [])
      response = connection.request(build_request(method, params))
      unless response.is_a?(Net::HTTPSuccess)
        raise Unavailable, "Metasploit returned HTTP #{response.code}"
      end

      payload = JSON.parse(response.body)
      raise Error, rpc_error_message(payload["error"]) if payload["error"]

      payload.fetch("result")
    rescue JSON::ParserError
      raise Unavailable, "Metasploit returned an invalid JSON response"
    rescue Net::OpenTimeout, Net::ReadTimeout, Timeout::Error, SystemCallError, SocketError, OpenSSL::SSL::SSLError => e
      raise Unavailable, "Cannot reach Metasploit: #{e.message}"
    end

    def build_request(method, params)
      Net::HTTP::Post.new(@base_url).tap do |request|
        request["Authorization"] = "Bearer #{@token}"
        request["Content-Type"] = "application/json"
        request.body = JSON.generate(
          jsonrpc: "2.0",
          method: method,
          id: SecureRandom.uuid,
          params: params
        )
      end
    end

    def connection
      Net::HTTP.new(@base_url.host, @base_url.port).tap do |http|
        http.open_timeout = @open_timeout
        http.read_timeout = @read_timeout
        if @base_url.scheme == "https"
          http.use_ssl = true
          http.verify_mode = OpenSSL::SSL::VERIFY_PEER
          http.ca_file = @ca_file if @ca_file.present?
        end
      end
    end

    def rpc_error_message(error)
      message = error.is_a?(Hash) ? error["message"] : error
      "Metasploit RPC error: #{message.to_s.truncate(300)}"
    end
  end
end
