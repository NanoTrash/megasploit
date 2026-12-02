class DashboardController < ApplicationController
  def show
    unless MsfRpc::Configuration.configured?
      @error = "Set MSF_RPC_TOKEN to connect the read-only Metasploit instance."
      return
    end

    @overview = MsfRpc::Overview.new(MsfRpc::Configuration.client).call
  rescue ArgumentError => e
    @error = e.message
  end
end
