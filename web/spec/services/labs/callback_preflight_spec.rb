require "rails_helper"
require "fileutils"

RSpec.describe Labs::CallbackPreflight do
  let(:compose) { instance_double(Labs::Compose) }

  before do
    @root = Dir.mktmpdir("callback-preflight", Rails.root.join("tmp"))
    File.write(File.join(@root, "docker-compose.yml"), "services: {}\n")
    allow(Labs::PathPolicy).to receive(:root).and_return(File.realpath(@root))
    @lab = Lab.create!(
      name: "Callback lab",
      working_directory: @root,
      verification_module: "exploit/linux/http/example",
      verification_action: "exploit",
      verification_options_text: "LHOST=127.0.0.1\nLPORT=4447"
    )
    @target = @lab.lab_targets.create!(name: "Vulnerable", host: "127.0.0.1", port: 18_811, purpose: "vulnerable", compose_service: "vulnerable")
    allow(compose).to receive(:exec).and_return(result("connected"))
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  def result(output, success: true)
    Labs::Compose::Result.new(output: output, success: success)
  end

  def free_port
    server = TCPServer.new("127.0.0.1", 0)
    server.addr[1]
  ensure
    server.close
  end

  def preflight
    described_class.new(@lab, compose: compose)
  end

  it "checks reverse and HTTP listener ports and callbacks" do
    reverse_port = free_port
    http_port = free_port
    @lab.update!(verification_options_text: <<~OPTIONS)
      LHOST=127.0.0.1
      LPORT=#{reverse_port}
      ReverseListenerBindAddress=127.0.0.1
      URIHOST=127.0.0.1
      URIPORT=#{http_port}
      SRVHOST=127.0.0.1
      SRVPORT=#{http_port}
    OPTIONS
    allow(compose).to receive(:exec).and_return(result("connected"))

    ports = preflight.listener_ports
    callback = preflight.container_callback

    expect(ports.success).to be(true)
    expect(ports.output).to include("127.0.0.1:#{reverse_port}", "127.0.0.1:#{http_port}")
    expect(callback.success).to be(true)
    expect(compose).to have_received(:exec).with("vulnerable", "bash", "-c", "exec 3<>/dev/tcp/127.0.0.1/#{reverse_port}")
    expect(compose).to have_received(:exec).with("vulnerable", "bash", "-c", "exec 3<>/dev/tcp/127.0.0.1/#{http_port}")
  end

  it "reports an occupied listener port" do
    server = TCPServer.new("127.0.0.1", 0)
    port = server.addr[1]
    @lab.update!(verification_options_text: "LHOST=127.0.0.1\nLPORT=#{port}\nReverseListenerBindAddress=127.0.0.1")

    response = preflight.listener_ports

    expect(response.success).to be(false)
    expect(response.output).to include("Listener port check failed", port.to_s)
  ensure
    server.close
  end

  it "requires a vulnerable Compose service for container probes" do
    @target.update!(compose_service: "")

    response = preflight.container_callback

    expect(response.success).to be(false)
    expect(response.output).to include("Compose service")
  end

  it "reports a failed container-to-host connection" do
    @lab.update!(verification_options_text: "LHOST=127.0.0.1\nLPORT=#{free_port}\nReverseListenerBindAddress=127.0.0.1")
    allow(compose).to receive(:exec).and_return(result("Connection refused", success: false))

    response = preflight.container_callback

    expect(response.success).to be(false)
    expect(response.output).to include("Container callback failed", "host gateway", "Connection refused")
  end

  it "skips callbacks for check-only verification" do
    @lab.update!(verification_action: "check")

    expect(preflight.listener_ports.output).to include("skipped")
    expect(preflight.container_callback.output).to include("skipped")
    expect(compose).not_to have_received(:exec)
  end
end
