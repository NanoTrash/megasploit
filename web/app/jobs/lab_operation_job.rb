class LabOperationJob < ApplicationJob
  queue_as :default

  def perform(lab_id, operation_token, operation)
    @lab = Lab.find(lab_id)
    @operation_token = operation_token
    return unless current_operation?

    output = case operation
    when "start" then Labs::Compose.new(@lab).start
    when "prepare" then Labs::Prepare.new(@lab).call { |steps| update_operation_steps(steps) }
    when "stop" then Labs::Compose.new(@lab).stop
    when "restart" then Labs::Compose.new(@lab).restart
    when "reset" then Labs::Compose.new(@lab).reset
    when "reset_stop" then Labs::Compose.new(@lab).reset_stop
    else
      raise ArgumentError, "Unsupported lab operation"
    end

    finish("succeeded", output.output) if output.success
    finish("failed", output.output) unless output.success
  rescue Labs::Compose::Error, ArgumentError => e
    finish("failed", e.message)
  end

  private

  def current_operation?
    @lab.operation_state == "running" && @lab.operation_token == @operation_token
  end

  def update_operation_steps(steps)
    @lab.with_lock do
      next unless current_operation?

      @lab.update!(operation_steps: steps)
    end
  end

  def finish(state, output)
    @lab.with_lock do
      next unless current_operation?

      @lab.update!(operation_state: state, operation_output: output.to_s.truncate(50_000), operation_finished_at: Time.current)
    end
  end
end
