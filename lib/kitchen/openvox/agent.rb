# frozen_string_literal: true

module Kitchen
  module Openvox
    # Debian's OpenVox package exposes the same binary name as Puppet.
    module Agent
      PUPPET = "/opt/puppetlabs/bin/puppet"

      def self.check
        <<~SH
          if ! dpkg-query -s openvox-agent 2>/dev/null | grep -q "^Status: .* ok installed$" || ! test -x #{PUPPET}; then
            echo "openvox_apply requires openvox-agent on Debian 12. Install it before converging." >&2
            exit 1
          fi
        SH
      end

      def self.apply(path)
        # Detailed exits distinguish resource failures (4, 6) from changes (2).
        <<~SH
          #{PUPPET} apply --detailed-exitcodes #{path} || {
            status=$?
            test "$status" -eq 2 || exit "$status"
          }
        SH
      end
    end
  end
end
