require "rails_helper"

RSpec.describe "Dashboard" do
  let(:client) { instance_double(MsfRpc::Client) }
  let(:entry) do
    MsfRpc::ModuleEntry.new(
      type: "exploit",
      name: "Breeze Upload",
      fullname: "exploit/unix/webapp/wp_breeze_gravatar_upload",
      rank: "excellent",
      disclosure_date: "2026-04-22"
    )
  end

  before do
    user = User.create!(
      email_address: "admin@example.test",
      password: "Local-Only-2026!",
      password_confirmation: "Local-Only-2026!",
      role: :admin
    )
    post session_path, params: { email_address: user.email_address, password: "Local-Only-2026!" }
    allow(MsfRpc::Configuration).to receive(:configured?).and_return(true)
    allow(MsfRpc::Configuration).to receive(:client).and_return(client)
  end

  it "shows live instance metrics" do
    allow(client).to receive(:version).and_return("6.5.14")
    allow(client).to receive(:workspaces).and_return([ { "name" => "default" } ])
    allow(client).to receive(:jobs).and_return({ "1" => "Exploit job" })
    allow(client).to receive(:sessions).and_return({})
    allow(client).to receive(:search_modules).with(no_args).and_return([ entry ])

    get dashboard_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Connected")
    expect(response.body).to include("6.5.14")
    expect(response.body).to include("Breeze Upload")
  end
end
