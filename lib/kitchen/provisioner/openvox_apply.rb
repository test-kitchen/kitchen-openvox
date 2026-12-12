# frozen_string_literal: true

require "kitchen"
require "tmpdir"
require_relative "../openvox/agent"
require_relative "../openvox/staging"
require_relative "../openvox/version"

module Kitchen
  module Provisioner
    class OpenvoxApply < Base
      kitchen_provisioner_api_version 2
      plugin_version Openvox::VERSION

      default_config :manifest, "manifests/site.pp"
      expand_path_for(:manifest) { |plugin| plugin[:manifest].is_a?(String) }

      default_config :root_path, "/tmp/kitchen-openvox"
      required_config :root_path do |_, path, _|
        # The transport also consumes this path directly, outside our shell wrapper.
        unless path.is_a?(String) && path.match?(%r{\A(?:/[a-zA-Z0-9_-][a-zA-Z0-9_.-]*)+\z})
          raise UserError, "root_path must be an absolute, shell-safe guest directory"
        end
      end

      def create_sandbox
        raise UserError, "openvox_apply supports Debian 12 with a Bourne shell" unless unix_os? && bourne_shell?

        source = config[:manifest]
        unless source.is_a?(String) && File.file?(source) && File.readable?(source)
          raise UserError, "Expected a readable manifest file at #{source.inspect}"
        end

        super
        File.chmod(0o700, sandbox_path)
        File.open(File.join(sandbox_path, "site.pp"), "wb", 0o600) do |file|
          IO.copy_stream(source, file)
        end
      end

      def install_command
        prefix_command(wrap_shell_code(Openvox::Agent.check))
      end

      def init_command
        prefix_command(wrap_shell_code(staging.prepare))
      end

      def run_command
        apply = sudo(Openvox::Agent.apply(remote_manifest))
        prefix_command(wrap_shell_code(staging.verify + apply))
      end

      private

      def staging
        Openvox::Staging.new(config[:root_path], remote_manifest)
      end

      def remote_manifest
        remote_path_join(config[:root_path], "site.pp")
      end
    end
  end
end
