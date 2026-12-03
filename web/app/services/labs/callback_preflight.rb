require "ipaddr"
require "socket"

module Labs
  class CallbackPreflight
    Endpoint = Struct.new(:host, :port, :bind_host, :listener_port, :kind, keyword_init: true) do
      def authority
        host.include?(":") ? "[#{host}]:#{port}" : "#{host}:#{port}"
      end

      def listener_authority
        bind_host.include?(":") ? "[#{bind_host}]:#{listener_port}" : "#{bind_host}:#{listener_port}"
      end
    end

    def initialize(lab, compose: Labs::Compose.new(lab))
      @lab = lab
      @compose = compose
    end

    def listener_ports
      endpoints = build_endpoints
      return result(true, "No callback listener options in the lab preset; port check skipped.") if endpoints.empty?

      with_listeners(endpoints) do
        checks = endpoints.uniq { |endpoint| [ endpoint.bind_host, endpoint.listener_port ] }.map do |endpoint|
          "#{endpoint.listener_authority} (#{endpoint.kind})"
        end
        result(true, "Listener ports available: #{checks.join(", ")}")
      end
    rescue ArgumentError, SystemCallError, SocketError, Labs::Compose::Error => e
      result(false, "Listener port check failed: #{e.message}. Stop the conflicting process or change the callback settings in the lab preset.")
    end

    def container_callback
      endpoints = build_endpoints
      return result(true, "No callback endpoints in the lab preset; container callback check skipped.") if endpoints.empty?

      target = @lab.lab_targets.find_by(purpose: "vulnerable")
      return result(false, "Add a vulnerable target with its Compose service before running container callback checks.") unless target&.compose_service.present?

      with_listeners(endpoints) do
        endpoints.uniq { |endpoint| [ endpoint.host, endpoint.port ] }.each do |endpoint|
          response = @compose.exec(target.compose_service, "bash", "-c", "exec 3<>/dev/tcp/#{endpoint.host}/#{endpoint.port}")
          next if response.success

          detail = response.output.to_s.truncate(500)
          return result(false, "Container callback failed from #{target.compose_service} to #{endpoint.authority} (#{endpoint.kind}). Check LHOST/URIHOST and the container host gateway. #{detail}")
        end
        checks = endpoints.map { |endpoint| "#{endpoint.authority} (#{endpoint.kind})" }
        result(true, "Container callback reachable from #{target.compose_service}: #{checks.join(", ")}")
      end
    rescue ArgumentError, SystemCallError, SocketError, Labs::Compose::Error => e
      result(false, "Container callback check failed: #{e.message}. Check the target Compose service and callback settings.")
    end

    private

    def build_endpoints
      return [] unless @lab.verification_action == "exploit"

      [ reverse_endpoint, http_endpoint ].compact
    end

    def reverse_endpoint
      options = @lab.verification_options
      return if %w[LHOST LPORT ReverseListenerBindAddress].all? { |name| options[name].blank? }

      host = ip_address(required_option(options, "LHOST"), "LHOST")
      bind_host = ip_address(options["ReverseListenerBindAddress"].presence || host, "ReverseListenerBindAddress", allow_unspecified: true)
      Endpoint.new(host: host, port: port_number(options["LPORT"], "LPORT"), bind_host: bind_host, listener_port: port_number(options["LPORT"], "LPORT"), kind: "reverse")
    end

    def http_endpoint
      options = @lab.verification_options
      return if %w[URIHOST URIPORT SRVHOST SRVPORT].all? { |name| options[name].blank? }

      host = ip_address(required_option(options, "URIHOST"), "URIHOST")
      port = options["URIPORT"].presence || options["SRVPORT"].presence
      raise ArgumentError, "HTTP callback requires URIPORT or SRVPORT" if port.blank?

      bind_host = ip_address(options["SRVHOST"].presence || "0.0.0.0", "SRVHOST", allow_unspecified: true)
      listener_port = options["SRVPORT"].presence || port
      Endpoint.new(host: host, port: port_number(port, "URIPORT"), bind_host: bind_host, listener_port: port_number(listener_port, "SRVPORT"), kind: "HTTP")
    end

    def required_option(options, name)
      value = options[name].to_s
      raise ArgumentError, "#{name} is required when callback options are configured" if value.empty?

      value
    end

    def port_number(value, name)
      port = Integer(value.to_s, 10)
      raise ArgumentError, "#{name} must be between 1 and 65535" unless port.between?(1, 65_535)

      port
    rescue ArgumentError
      raise ArgumentError, "#{name} must be an integer between 1 and 65535"
    end

    def ip_address(value, name, allow_unspecified: false)
      address = IPAddr.new(value.to_s)
      unspecified = address == IPAddr.new("0.0.0.0") || address == IPAddr.new("::")
      allowed = LabTarget::ALLOWED_NETWORKS.any? { |network| network.include?(address) }
      raise ArgumentError, "#{name} must be a local/private IP address" unless allowed || (allow_unspecified && unspecified)

      address.to_s
    rescue IPAddr::InvalidAddressError
      raise ArgumentError, "#{name} must be an IP address"
    end

    def with_listeners(endpoints)
      servers = []
      endpoints.uniq { |endpoint| [ endpoint.bind_host, endpoint.listener_port ] }.each do |endpoint|
        servers << TCPServer.new(endpoint.bind_host, endpoint.listener_port)
      end
      yield
    ensure
      servers.each { |server| server.close unless server.closed? }
    end

    def result(success, output)
      Labs::Compose::Result.new(output: output, success: success)
    end
  end
end
