class DashboardController < ApplicationController
  def show
    unless MsfRpc::Configuration.configured?
      @error = "Configure the Metasploit instance in Settings or provide MSF_RPC_TOKEN through the environment."
      return
    end

    @overview = MsfRpc::Overview.new(MsfRpc::Configuration.client).call
  rescue ArgumentError => e
    @error = e.message
  end
end
