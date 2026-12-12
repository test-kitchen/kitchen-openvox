# frozen_string_literal: true

module Kitchen
  module Openvox
    # Both the upload and these checks run as the transport user. Only the
    # subsequent OpenVox invocation may run under sudo.
    class Staging
      def initialize(root, path)
        @root = root
        @path = path
      end

      def prepare
        <<~SH
          mkdir -p -m 700 #{@root} || exit 1
          #{check_directory}
          if test -e #{@path} || test -L #{@path}; then
            #{check_file}
            unlink #{@path} || exit 1
          fi
          (umask 077 && set -C && : > #{@path}) || exit 1
        SH
      end

      def verify
        <<~SH
          #{check_directory}
          #{check_file}
        SH
      end

      private

      def check_directory
        <<~SH
          if test ! -d #{@root} || test -L #{@root} || test "$(stat -c %u:%a #{@root})" != "$(id -u):700"; then
            echo "Unsafe staging path. Expected a private directory owned by the transport user (mode 0700)." >&2
            exit 1
          fi
        SH
      end

      def check_file
        <<~SH
          if test ! -f #{@path} || test -L #{@path} || test "$(stat -c %u:%a:%h #{@path})" != "$(id -u):600:1"; then
            echo "Unsafe staging path. Expected a regular file owned by the transport user (mode 0600, one link)." >&2
            exit 1
          fi
        SH
      end
    end
  end
end
