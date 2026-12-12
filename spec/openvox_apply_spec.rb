# frozen_string_literal: true

require "fileutils"
require "kitchen"
require "open3"
require "tmpdir"

RSpec.describe "openvox_apply" do
  let(:platform) { Kitchen::Platform.new(name: "debian-12") }
  let(:transport) { instance_double(Kitchen::Transport::Base) }
  let(:connection) { instance_double(Kitchen::Transport::Base::Connection) }
  let(:instance) do
    instance_double(Kitchen::Instance, name: "default-debian", to_str: "default-debian",
      platform:, transport:, logger: Logger.new(nil))
  end

  around do |example|
    Dir.mktmpdir do |dir|
      @project = dir
      FileUtils.mkdir_p(File.join(dir, "manifests"))
      File.write(File.join(dir, "manifests/site.pp"), "notify { 'default': }")
      example.run
    end
  end

  def provisioner(**options)
    Kitchen::Provisioner.for_plugin("openvox_apply", { kitchen_root: @project }.merge(options))
      .finalize_config!(instance)
  end

  it "advertises the plugin version and provisioner API through Core" do
    expect(provisioner.class.diagnose).to include(version: "0.1.0", api_version: 2)
  end

  it "transfers only the configured manifest and applies it through the selected connection" do
    source = "local file; echo unexpected.pp"
    File.write(File.join(@project, source), "notify { 'custom': }")
    plugin = provisioner(manifest: source, root_path: "/tmp/custom", command_prefix: "env")
    state = { hostname: "guest" }
    expect(transport).to receive(:connection).with(state).and_yield(connection)
    expect(connection).to receive(:execute).with(include("openvox-agent")).ordered
    expect(connection).to receive(:execute).with(include("mkdir", "/tmp/custom")).ordered
    expect(connection).to receive(:upload).ordered do |files, remote|
      expect(remote).to eq("/tmp/custom")
      expect(files.map { |file| File.basename(file) }).to eq(["site.pp"])
      expect(File.stat(files.first).mode & 0o777).to eq(0o600)
      expect(File.read(files.first)).to eq("notify { 'custom': }")
    end
    expect(connection).to receive(:execute).with(nil).ordered
    expect(connection).to receive(:execute_with_retry).ordered do |command, *_|
      expect(command).to start_with("env sh")
      expect(command).to include("sudo -E /opt/puppetlabs/bin/puppet apply --detailed-exitcodes /tmp/custom/site.pp")
      expect(command).not_to include(source)
    end
    plugin.call(state)
    expect(File).not_to exist(plugin.sandbox_path)
  end

  it "cleans the sandbox and surfaces failed transfers without applying" do
    plugin = provisioner
    allow(transport).to receive(:connection).and_yield(connection)
    allow(connection).to receive(:execute)
    allow(connection).to receive(:upload).and_raise(Kitchen::Transport::TransportFailed, "transfer failed")
    expect { plugin.call({}) }.to raise_error(Kitchen::ActionFailed, /transfer failed/)
    expect(File).not_to exist(plugin.sandbox_path)
  end

  it "rejects a missing manifest before opening the transport" do
    expect { provisioner(manifest: "missing.pp").call({}) }.to raise_error(Kitchen::UserError, /missing.pp/)
  end

  it "rejects directories and malformed manifest settings" do
    ["manifests", nil, 42, []].each do |value|
      expect { provisioner(manifest: value).call({}) }.to raise_error(Kitchen::UserError, /manifest/)
    end
  end

  it "rejects shell metacharacters and ambiguous remote paths before upload" do
    ["/", "../root", "/tmp/../var", "/tmp/a;id", "/tmp/a'b", "/tmp/a\nb", nil].each do |path|
      expect { provisioner(root_path: path).call({}) }.to raise_error(Kitchen::UserError, /root_path/)
    end
  end

  it "refuses Windows before running any commands" do
    allow(instance).to receive(:platform).and_return(Kitchen::Platform.new(name: "windows"))
    expect { provisioner.call({}) }.to raise_error(Kitchen::UserError, /Debian/)
  end

  it "explains the missing package even when a puppet executable exists" do
    command = provisioner.install_command
      .sub("dpkg-query -s openvox-agent", "false")
      .sub("/opt/puppetlabs/bin/puppet", "/bin/sh")
    _, error, status = Open3.capture3("sh", "-c", command)
    expect(status.exitstatus).to eq(1)
    expect(error).to include("openvox-agent")
  end

  it "accepts only unchanged and changed results, preserving other exit codes" do
    command = provisioner(sudo: false).run_command
    expect(command).not_to include("sudo")
    [0, 2, 1, 4, 6, 127].each do |code|
      script = command.sub("/opt/puppetlabs/bin/puppet", "sh -c \"exit #{code}\"")
      _, error, status = Open3.capture3("sh", "-c", script)
      expect(status.exitstatus).to eq([0, 2].include?(code) ? 0 : code), error
    end
  end
end
