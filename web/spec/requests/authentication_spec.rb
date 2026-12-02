require "rails_helper"

RSpec.describe "Authentication" do
  let!(:user) do
    User.create!(
      email_address: "admin@example.test",
      password: "Local-Only-2026!",
      password_confirmation: "Local-Only-2026!",
      role: :admin
    )
  end

  it "redirects an anonymous user to sign in" do
    get root_path

    expect(response).to redirect_to(new_session_path)
  end

  it "signs in and signs out with the generated session flow" do
    post session_path, params: {
      email_address: user.email_address,
      password: "Local-Only-2026!"
    }

    expect(response).to redirect_to(root_path)
    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Clarity before action.")

    delete session_path
    expect(response).to have_http_status(:see_other)
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "rejects an invalid password" do
    post session_path, params: {
      email_address: user.email_address,
      password: "incorrect-password"
    }

    expect(response).to redirect_to(new_session_path)
    get root_path
    expect(response).to redirect_to(new_session_path)
  end
end
