require "rails_helper"
require "webmock/rspec"

RSpec.describe Labs::TargetHealth do
  def build_target(attributes = {})
    LabTarget.new({
      lab: Lab.new(name: "Lab"),
      name: "Vulnerable",
      host: "127.0.0.1",
      port: 8081,
      scheme: "http",
      purpose: "vulnerable",
      health_path: "/"
    }.merge(attributes))
  end

  it "marks an HTTP target reachable when the service responds" do
    stub_request(:get, "http://127.0.0.1:8081/").to_return(status: 200, body: "lab")

    result = described_class.call(build_target)

    expect(result.state).to eq("reachable")
    expect(result.detail).to eq("HTTP 200")
  end

  it "reports connection failures without raising into the controller" do
    stub_request(:get, "http://127.0.0.1:8081/").to_raise(Errno::ECONNREFUSED)

    result = described_class.call(build_target)

    expect(result.state).to eq("unreachable")
    expect(result.detail).to be_present
  end

  it "checks a TCP target by opening and closing a connection" do
    socket = instance_double(Socket, close: nil)
    allow(Socket).to receive(:tcp).with("127.0.0.1", 8081, connect_timeout: 1).and_yield(socket)

    result = described_class.call(build_target(scheme: "tcp"))

    expect(result.state).to eq("reachable")
    expect(socket).to have_received(:close)
  end

  it "does not make a network request for an invalid public target" do
    result = described_class.call(build_target(host: "192.0.2.1"))

    expect(result.state).to eq("unreachable")
    expect(result.detail).to eq("Invalid target configuration")
  end
end
