require "rails_helper"

RSpec.describe "Metasploit instance settings" do
  let(:user) do
    User.create!(email_address: "admin@example.test", password: "password", password_confirmation: "password", role: :admin)
  end
  let(:instance_params) do
    {
      msf_instance: {
        name: "Local lab",
        base_url: "http://127.0.0.1:8083/api/v1/json-rpc",
        api_token: "secret-token",
        ca_file: ""
      }
    }
  end

  before do
    post session_path, params: { email_address: user.email_address, password: "password" }
  end

  it "allows an administrator to save an encrypted instance with an audit event" do
    expect {
      post msf_instance_path, params: instance_params
    }.to change(MsfInstance, :count).by(1).and change(AuditEvent, :count).by(1)

    expect(response).to redirect_to(msf_instance_path)
    expect(AuditEvent.last.action).to eq("msf_instance.created")
    expect(AuditEvent.last.metadata).not_to have_key("api_token")

    follow_redirect!
    expect(response.body).to include("Local lab")
    expect(response.body).not_to include("secret-token")
  end

  it "keeps the current token when an update leaves the token blank" do
    instance = MsfInstance.create!(instance_params[:msf_instance])

    patch msf_instance_path, params: {
      msf_instance: {
        name: "Renamed lab",
        base_url: instance.base_url,
        api_token: "",
        ca_file: ""
      }
    }

    expect(response).to redirect_to(msf_instance_path)
    expect(instance.reload.name).to eq("Renamed lab")
    expect(instance.api_token).to eq("secret-token")
    expect(AuditEvent.last.metadata).not_to have_key("api_token_rotated")
  end

  it "records token rotation without storing the token in audit metadata" do
    instance = MsfInstance.create!(instance_params[:msf_instance])

    patch msf_instance_path, params: {
      msf_instance: instance_params[:msf_instance].merge(api_token: "rotated-token")
    }

    expect(instance.reload.api_token).to eq("rotated-token")
    expect(AuditEvent.last.action).to eq("msf_instance.updated")
    expect(AuditEvent.last.metadata["api_token_rotated"]).to be(true)
    expect(AuditEvent.last.metadata.to_s).not_to include("rotated-token")
  end

  it "rejects an invalid endpoint without saving an instance" do
    instance_params[:msf_instance][:base_url] = "http://192.0.2.1:8083/api/v1/json-rpc"

    expect {
      post msf_instance_path, params: instance_params
    }.not_to change(MsfInstance, :count)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "denies settings access and changes to non-administrators" do
    user.update!(role: :operator)

    get msf_instance_path
    expect(response).to redirect_to(root_path)

    expect {
      post msf_instance_path, params: instance_params
    }.not_to change(MsfInstance, :count)
    expect(response).to redirect_to(root_path)
  end
end
