require "json"
require "open3"

module Labs
  class Compose
    class Error < StandardError; end

    OUTPUT_LIMIT = 50_000
    Result = Struct.new(:output, :success, keyword_init: true)
    Container = Struct.new(:name, :service, :state, :health, :status, keyword_init: true)

    def initialize(lab)
      @lab = lab
      @working_directory = Labs::PathPolicy.directory(lab.working_directory)
      @compose_files = lab.compose_files.map { |path| Labs::PathPolicy.file(path, @working_directory) }
    end

    def start
      stop_exploit_helpers(execute([ "up", "-d", *@lab.services ], timeout: 180))
    end

    def stop
      execute([ "stop" ], timeout: 90)
    end

    def restart
      stop_exploit_helpers(execute([ "restart", *@lab.services ], timeout: 90))
    end

    def reset
      stopped = execute([ "down", "--volumes", "--remove-orphans" ], timeout: 120)
      return stopped unless stopped.success

      started = stop_exploit_helpers(execute([ "up", "-d", *@lab.services ], timeout: 180))
      Result.new(output: clean_output([ stopped.output, started.output ].join, OUTPUT_LIMIT), success: started.success)
    end

    def reset_stop
      reset_result = reset
      return reset_result unless reset_result.success

      stopped = stop
      Result.new(output: clean_output([ reset_result.output, stopped.output ].join, OUTPUT_LIMIT), success: stopped.success)
    end

    def stop_services(services = @lab.exploit_stop_services)
      return Result.new(output: "", success: true) if services.empty?

      execute([ "stop", *services ], timeout: 30)
    end

    def exec(service, *arguments)
      execute([ "exec", "-T", service, *arguments ], timeout: 20)
    end

    def logs
      execute([ "logs", "--no-color", "--tail", "100", *@lab.services ], timeout: 20)
    end

    def containers
      result = execute([ "ps", "--format", "json" ], timeout: 20)
      raise Error, clean_output(result.output, 1000) unless result.success

      result.output.lines.filter_map do |line|
        next if line.strip.empty?

        attributes = JSON.parse(line)
        Container.new(
          name: attributes["Name"],
          service: attributes["Service"],
          state: attributes["State"],
          health: attributes["Health"].presence || "not configured",
          status: attributes["Status"]
        )
      rescue JSON::ParserError
        raise Error, "Docker Compose returned invalid container status"
      end
    end

    private

    def stop_exploit_helpers(result)
      return result unless result.success

      stopped = stop_services
      Result.new(output: clean_output([ result.output, stopped.output ].join), success: stopped.success)
    end

    def execute(arguments, timeout:)
      output = nil
      status = nil
      Open3.popen3(*command(arguments), chdir: @working_directory) do |stdin, stdout, stderr, wait_thread|
        stdin.close
        stdout_reader = Thread.new { stdout.read }
        stderr_reader = Thread.new { stderr.read }

        unless wait_thread.join(timeout)
          terminate(wait_thread)
          raise Error, "Docker Compose timed out after #{timeout} seconds"
        end

        status = wait_thread.value
        output = [ stdout_reader.value, stderr_reader.value ].join
      end
      Result.new(output: clean_output(output), success: status.success?)
    rescue Errno::ENOENT
      raise Error, "docker-compose is not installed or is not available in PATH"
    rescue ArgumentError => e
      raise Error, e.message
    end

    def command(arguments)
      [
        "docker-compose",
        "--project-name", @lab.project_name,
        *@compose_files.flat_map { |path| [ "--file", path ] },
        *arguments
      ]
    end

    def terminate(wait_thread)
      Process.kill("TERM", wait_thread.pid)
      return if wait_thread.join(5)

      Process.kill("KILL", wait_thread.pid)
      wait_thread.join
    rescue Errno::ESRCH
      nil
    end

    def clean_output(output, limit = OUTPUT_LIMIT)
      output.to_s.gsub(/\e\[[0-9;]*m/, "").delete("\0").truncate(limit)
    end
  end
end
