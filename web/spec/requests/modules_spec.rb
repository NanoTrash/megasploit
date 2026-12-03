require "rails_helper"

RSpec.describe "Modules" do
  let(:client) { instance_double(MsfRpc::Client) }
  let(:entry) do
    MsfRpc::ModuleEntry.new(
      type: "exploit",
      name: "WordPress Breeze Cache Gravatar Arbitrary File Upload",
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
    @previous_modules_root = ENV["MEGASPLOIT_MODULES_ROOT"]
    ENV["MEGASPLOIT_MODULES_ROOT"] = Rails.root.join("storage/modules").to_s
  end

  after do
    if @previous_modules_root
      ENV["MEGASPLOIT_MODULES_ROOT"] = @previous_modules_root
    else
      ENV.delete("MEGASPLOIT_MODULES_ROOT")
    end
  end

  it "shows matching modules from the RPC catalog" do
    allow(client).to receive(:search_modules).with("breeze").and_return([ entry ])

    get modules_path, params: { q: "breeze" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("WordPress Breeze Cache Gravatar Arbitrary File Upload")
    expect(response.body).to include("exploit/unix/webapp/wp_breeze_gravatar_upload")
    expect(response.body).to include("1 result")
  end

  it "keeps local modules separate from framework results" do
    framework_entry = MsfRpc::ModuleEntry.new(type: "exploit", name: "Microsoft Windows Authenticated User Code Execution", fullname: "exploit/windows/smb/psexec", rank: "manual", disclosure_date: "1999-01-01")
    catalog = instance_double(DeveloperModules::Catalog)
    allow(DeveloperModules::Catalog).to receive(:new).and_return(catalog)
    allow(catalog).to receive(:entries).and_return([ entry ])
    allow(catalog).to receive(:select).with([ entry ], query: "breeze").and_return([ entry ])
    allow(catalog).to receive(:select).with([ entry ], query: "breeze", metadata: [ entry ]).and_return([ entry ])
    allow(client).to receive(:search_modules).with("breeze").and_return([ framework_entry ])
    allow(client).to receive(:module_info).with("exploit", "unix/webapp/wp_breeze_gravatar_upload").and_return(
      { "name" => entry.name, "fullname" => entry.fullname, "rank" => entry.rank, "disclosuredate" => entry.disclosure_date }
    )

    get modules_path, params: { q: "breeze" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Your modules")
    expect(response.body).to include("Metasploit Framework catalog")
    expect(response.body.scan("WordPress Breeze Cache Gravatar Arbitrary File Upload").size).to eq(1)
    expect(response.body).to include("exploit/windows/smb/psexec")
  end

  it "keeps local modules visible when the framework catalog is unavailable" do
    catalog = instance_double(DeveloperModules::Catalog)
    allow(DeveloperModules::Catalog).to receive(:new).and_return(catalog)
    allow(catalog).to receive(:entries).and_return([ entry ])
    allow(catalog).to receive(:select).with([ entry ], query: "").and_return([ entry ])
    allow(client).to receive(:search_modules).and_raise(MsfRpc::Unavailable, "Cannot reach Metasploit")

    get modules_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Your modules")
    expect(response.body).to include("exploit/unix/webapp/wp_breeze_gravatar_upload")
    expect(response.body).to include("your independent local modules remain available above")
  end

  it "shows an empty state when no modules match" do
    allow(client).to receive(:search_modules).with("missing").and_return([])

    get modules_path, params: { q: "missing" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("No framework modules to display")
  end

  it "links standard framework module types without breaking the catalog" do
    encoder = MsfRpc::ModuleEntry.new(type: "encoder", name: "Service Encoder", fullname: "encoder/x86/service", rank: "manual", disclosure_date: nil)
    allow(client).to receive(:search_modules).with("psexec").and_return([ encoder ])

    get modules_path, params: { q: "psexec" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("encoder/x86/service")
    expect(response.body).to include("/modules/encoder/")
  end

  it "shows RPC failures without exposing a backtrace" do
    allow(client).to receive(:search_modules).and_raise(MsfRpc::Unavailable, "Cannot reach Metasploit")

    get modules_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Metasploit connection needs attention")
    expect(response.body).to include("Cannot reach Metasploit")
  end

  it "preserves the selected lab target through search and module links" do
    target = LabTarget.new(lab: Lab.new(name: "Breeze lab"), name: "Vulnerable", host: "127.0.0.1", port: 8081)
    target.id = 1
    relation = instance_double(ActiveRecord::Relation, find_by: target)
    allow(LabTarget).to receive(:includes).with(:lab).and_return(relation)
    allow(client).to receive(:search_modules).with("breeze").and_return([ entry ])

    get modules_path, params: { q: "breeze", lab_target_id: target.id }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Breeze lab")
    expect(response.body).to include('name="lab_target_id"')
    expect(response.body).to include("lab_target_id=1")
  end

  it "shows module metadata and options" do
    allow(client).to receive(:module_info).with("exploit", "unix/webapp/wp_breeze_gravatar_upload").and_return(
      {
        "type" => "exploit",
        "name" => "Breeze Upload",
        "fullname" => "exploit/unix/webapp/wp_breeze_gravatar_upload",
        "description" => "Uploads a file through Gravatar caching.",
        "rank" => "excellent",
        "platform" => "PHP",
        "privileged" => false,
        "check" => true,
        "targets" => { "0" => "Breeze Cache <= 2.4.4" },
        "notes" => { "Stability" => [ "crash-safe" ] },
        "references" => [ [ "CVE", "2026-3844" ] ],
        "options" => {
          "POSTID" => { "type" => "integer", "required" => true, "advanced" => false, "default" => 1, "desc" => "Post ID" },
          "URIHOST" => { "type" => "address", "required" => false, "advanced" => true, "desc" => "Callback host" }
        }
      }
    )

    get module_path(type: "exploit", fullname: "unix/webapp/wp_breeze_gravatar_upload")

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Breeze Upload")
    expect(response.body).to include("Uploads a file through Gravatar caching.")
    expect(response.body).to include("POSTID")
    expect(response.body).to include("CVE-2026-3844")
  end
end
