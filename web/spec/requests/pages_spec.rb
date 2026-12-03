require "rails_helper"

RSpec.describe "Public landing" do
  it "explains the developer workflow and links to the sign-in panel" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Не ждите 2–3 месяца")
    expect(response.body).to include("msfconsole")
    expect(response.body).to include("Upstream review остаётся необходим")
    expect(response.body).to include("Перейти к панели Megasploit")
    expect(response.body).to include('href="/session/new"')
  end

  it "redirects an authenticated developer to the dashboard" do
    user = User.create!(
      email_address: "developer@example.test",
      password: "password",
      password_confirmation: "password",
      role: :operator
    )
    post session_path, params: { email_address: user.email_address, password: "password" }

    get root_path

    expect(response).to redirect_to(dashboard_path)
  end
end
