FROM debian:12-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl openssh-server sudo \
    && curl -fsSL https://apt.voxpupuli.org/openvox9-release-debian12.deb -o /tmp/openvox.deb \
    && dpkg -i /tmp/openvox.deb && apt-get update \
    && apt-get install -y --no-install-recommends openvox-agent \
    && /opt/puppetlabs/bin/puppet --version
RUN useradd -m -s /bin/bash kitchen && mkdir -p /run/sshd /home/kitchen/.ssh \
    && echo 'kitchen ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/kitchen
CMD ["/usr/sbin/sshd", "-D", "-e", "-o", "PasswordAuthentication=no"]
