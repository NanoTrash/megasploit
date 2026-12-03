module Labs
  class Prepare
    STEP_NAMES = [ "Compose services", "Target health", "Listener ports", "Container callback" ].freeze

    def initialize(lab, compose: Labs::Compose.new(lab), callback_preflight: nil, health_timeout: 90)
      @lab = lab
      @compose = compose
      @callback_preflight = callback_preflight || Labs::CallbackPreflight.new(lab, compose: compose)
      @health_timeout = health_timeout
      @steps = []
    end

    def call(&on_step)
      @on_step = on_step

      compose = perform_step(STEP_NAMES[0]) { @compose.start }
      return finish(false) unless compose.success

      targets = perform_step(STEP_NAMES[1]) { wait_for_targets }
      return finish(false) unless targets.success

      ports = perform_step(STEP_NAMES[2]) { @callback_preflight.listener_ports }
      return finish(false) unless ports.success

      callback = perform_step(STEP_NAMES[3]) { @callback_preflight.container_callback }
      return finish(false) unless callback.success

      finish(true)
    end

    private

    def perform_step(name)
      step = { "name" => name, "state" => "running", "detail" => "" }
      @steps << step
      publish
      response = yield
      step["state"] = response.success ? "succeeded" : "failed"
      step["detail"] = response.output.to_s.truncate(2000)
      publish
      response
    rescue Labs::Compose::Error, ArgumentError => e
      step["state"] = "failed"
      step["detail"] = e.message.to_s.truncate(2000)
      publish
      Labs::Compose::Result.new(output: step["detail"], success: false)
    end

    def wait_for_targets
      targets = @lab.lab_targets.to_a
      return Labs::Compose::Result.new(output: "Add at least one verification target before preparing the lab.", success: false) if targets.empty?

      deadline = monotonic_time + @health_timeout
      health = {}
      loop do
        health = targets.index_with { |target| Labs::TargetHealth.call(target) }
        break if health.values.all? { |result| result.state == "reachable" }
        break if monotonic_time >= deadline

        sleep 2
      end

      details = targets.map { |target| "#{target.name}: #{health[target].state} · #{health[target].detail}" }
      success = health.values.all? { |result| result.state == "reachable" }
      output = success ? "All targets reachable — #{details.join("; ")}" : "Targets did not become ready within #{@health_timeout} seconds — #{details.join("; ")}"
      Labs::Compose::Result.new(output: output, success: success)
    end

    def finish(success)
      output = @steps.map { |step| "#{step["name"]}: #{step["state"]} — #{step["detail"]}" }
      output << "Ready for verification" if success
      Labs::Compose::Result.new(output: output.join("\n"), success: success)
    end

    def publish
      @on_step&.call(@steps.map(&:dup))
    end

    def monotonic_time
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
  end
end
