require "rails_helper"
require "fileutils"

RSpec.describe Labs::Repository do
  before do
    @root = Dir.mktmpdir("lab-repository", Rails.root.join("tmp"))
    @directory = File.join(@root, "sample")
    FileUtils.mkdir_p(@directory)
    File.write(File.join(@directory, "docker-compose.yml"), "services: {}\n")
    File.write(File.join(@directory, "lab.yml"), <<~YAML)
      name: Sample lab
      description: Original description
      project_name: sample-lab
      compose_files:
        - docker-compose.yml
      verification:
        module: exploit/linux/http/example
        action: exploit
        options:
          LHOST: 127.0.0.1
          LPORT: 4447
          AutoCheck: true
      targets:
        - name: Vulnerable
          host: 127.0.0.1
          port: 18081
          purpose: vulnerable
          expected_version: "1.0"
          health_path: /
          compose_service: vulnerable
    YAML
    allow(Labs::PathPolicy).to receive(:root).and_return(File.realpath(@root))
  end

  after do
    FileUtils.remove_entry(@root) if @root && File.exist?(@root)
  end

  it "discovers a lab.yml definition" do
    entries = described_class.new.available

    expect(entries.size).to eq(1)
    expect(entries.first.name).to eq("Sample lab")
    expect(entries.first.project_name).to eq("sample-lab")
    expect(entries.first.error).to be_nil
  end

  it "loads a lab and its verification preset without starting containers" do
    expect(Labs::Compose).not_to receive(:new)

    result = described_class.new.load_all

    expect(result.created).to eq(1)
    expect(result.errors).to be_empty
    lab = Lab.find_by!(project_name: "sample-lab")
    expect(lab.working_directory).to eq(File.realpath(@directory))
    expect(lab.verification_options_text).to include("AutoCheck=true")
    expect(lab.lab_targets.first.compose_service).to eq("vulnerable")
  end

  it "updates without duplicates and preserves target scope links" do
    described_class.new.load_all
    lab = Lab.find_by!(project_name: "sample-lab")
    scope = TargetScope.create!(creator: User.create!(email_address: "scope@example.test", password: "password", password_confirmation: "password"), name: "Local", targets_text: "127.0.0.0/24", ports_text: "18081")
    lab.lab_targets.first.update!(target_scope: scope)
    File.write(File.join(@directory, "lab.yml"), File.read(File.join(@directory, "lab.yml")).sub("Original description", "Updated description"))

    expect {
      expect(described_class.new.load_all.updated).to eq(1)
    }.not_to change(Lab, :count)

    expect(lab.reload.description).to eq("Updated description")
    expect(lab.lab_targets.count).to eq(1)
    expect(lab.lab_targets.first.target_scope).to eq(scope)
  end

  it "reports invalid definitions without blocking valid labs" do
    FileUtils.mkdir_p(File.join(@root, "broken"))
    File.write(File.join(@root, "broken", "lab.yml"), "unknown: true\n")

    result = described_class.new.load_all

    expect(result.created).to eq(1)
    expect(result.errors.join).to include("broken", "unsupported keys")
  end

  it "does not update a lab while its operation is running" do
    described_class.new.load_all
    lab = Lab.find_by!(project_name: "sample-lab")
    lab.update!(operation: "prepare", operation_state: "running")

    result = described_class.new.load_all

    expect(result.errors.join).to include("operation is already running")
  end
end
