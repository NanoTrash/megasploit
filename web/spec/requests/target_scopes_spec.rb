require "rails_helper"

RSpec.describe "Target scopes" do
  let(:user) do
    User.create!(email_address: "admin@example.test", password: "password", password_confirmation: "password", role: :admin)
  end

  before do
    post session_path, params: { email_address: user.email_address, password: "password" }
  end

  it "allows an administrator to create a scope and its audit event" do
    get new_target_scope_path
    expect(response).to have_http_status(:ok)

    expect {
      post target_scopes_path, params: {
        target_scope: {
          name: "Local Breeze lab",
          targets_text: "127.0.0.0/24",
          ports_text: "8081,8082",
          enabled: true
        }
      }
    }.to change(TargetScope, :count).by(1).and change(AuditEvent, :count).by(1)

    expect(response).to redirect_to(target_scopes_path)
    expect(AuditEvent.last.action).to eq("target_scope.created")
  end

  it "rejects an invalid scope" do
    expect {
      post target_scopes_path, params: {
        target_scope: { name: "Invalid", targets_text: "localhost", ports_text: "8081", enabled: true }
      }
    }.not_to change(TargetScope, :count)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "denies scope management to a viewer" do
    user.update!(role: :viewer)

    get target_scopes_path
    expect(response).to redirect_to(root_path)

    expect {
      post target_scopes_path, params: {
        target_scope: { name: "Forbidden", targets_text: "127.0.0.0/24", ports_text: "8081", enabled: true }
      }
    }.not_to change(TargetScope, :count)
  end
end
