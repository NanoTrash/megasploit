require "net/http"
require "openssl"
require "socket"
require "uri"

module Labs
  class TargetHealth
    Result = Struct.new(:state, :detail, keyword_init: true)

    def self.call(target)
      new(target).call
    end

    def initialize(target)
      @target = target
    end

    def call
      return Result.new(state: "unreachable", detail: "Invalid target configuration") unless @target.valid?
      return tcp_health if @target.scheme == "tcp"

      http_health
    rescue Timeout::Error, SystemCallError, SocketError, OpenSSL::SSL::SSLError => e
      Result.new(state: "unreachable", detail: e.message.to_s.truncate(200))
    end

    private

    def http_health
      uri = URI.parse("#{@target.endpoint}#{@target.health_path}")
      response = Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: uri.scheme == "https",
        verify_mode: OpenSSL::SSL::VERIFY_PEER,
        open_timeout: 1,
        read_timeout: 1
      ) { |http| http.get(uri.request_uri) }

      Result.new(state: "reachable", detail: "HTTP #{response.code}")
    rescue URI::InvalidURIError => e
      Result.new(state: "unreachable", detail: e.message.to_s.truncate(200))
    end

    def tcp_health
      Socket.tcp(@target.host, @target.port, connect_timeout: 1, &:close)
      Result.new(state: "reachable", detail: "TCP connection established")
    end
  end
end
