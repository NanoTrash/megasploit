require "rails_helper"
require "fileutils"

RSpec.describe Lab do
  before do
    @root = Dir.mktmpdir("lab-model", Rails.root.join("tmp"))
    @directory = File.join(@root, "breeze")
    FileUtils.mkdir_p(@directory)
    File.write(File.join(@directory, "docker-compose.yml"), "services: {}\n")
    allow(Labs::PathPolicy).to receive(:root).and_return(File.realpath(@root))
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  def build_lab(attributes = {})
    described_class.new({
      name: "Breeze verification",
      working_directory: @directory,
      compose_files_text: "docker-compose.yml"
    }.merge(attributes))
  end

  it "saves a Compose lab inside the configured lab root" do
    lab = build_lab

    expect(lab).to be_valid
    expect(lab.project_name).to eq("breeze-verification")
    expect(lab.compose_files).to eq([ "docker-compose.yml" ])
  end

  it "rejects a directory outside the configured lab root" do
    lab = build_lab(working_directory: File.dirname(@root))

    expect(lab).not_to be_valid
    expect(lab.errors[:working_directory].join).to match(/outside MEGASPLOIT_LABS_ROOT/)
  end

  it "rejects a missing Compose file" do
    lab = build_lab(compose_files_text: "missing.yml")

    expect(lab).not_to be_valid
    expect(lab.errors[:compose_files_text].join).to match(/does not exist/)
  end

  it "rejects an invalid managed service name" do
    lab = build_lab(services_text: "vuln;whoami")

    expect(lab).not_to be_valid
    expect(lab.errors[:services_text]).to include("contains an invalid Compose service name")
  end
end
