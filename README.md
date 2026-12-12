# kitchen-openvox

Use `openvox_apply` to apply one local manifest on a Debian 12 guest with
OpenVox 9. Test Kitchen supplies the driver and transport. The provisioner
checks for the agent package, stages the manifest and runs the standalone
`/opt/puppetlabs/bin/puppet apply` command.

The gem targets Ruby 4.0 or later on the host and Test Kitchen 5.x. This is
an unreleased candidate. To try it now, see [Test the candidate](#test-the-candidate).

## Prepare a Debian 12 guest

Preinstall `openvox-agent` in the guest image. Run these commands as root
on a fresh guest, following the [OpenVox Linux installation guide](https://docs.openvoxproject.org/openvox/latest/install_linux.html).

```sh
apt-get update
apt-get install -y ca-certificates curl
curl -fsSL https://apt.voxpupuli.org/openvox9-release-debian12.deb -o /tmp/openvox.deb
dpkg -i /tmp/openvox.deb
apt-get update
apt-get install -y openvox-agent
/opt/puppetlabs/bin/puppet --version
```

Standalone apply needs no agent service or server enrolment. The provisioner
does not install packages, sync modules or configure Hiera. Include any
required modules and data in the guest image.

## Configure Kitchen

Add this section to a project with a Debian 12 driver and an SSH transport.

```yaml
provisioner:
  name: openvox_apply
  manifest: manifests/site.pp
```

The default `manifest` is `manifests/site.pp` relative to the Kitchen project
root. Use a trusted manifest. Kitchen runs it with `sudo -E` by default.
Set `sudo: false` for a root connection. The transport user needs write
access to a dedicated `root_path` (default `/tmp/kitchen-openvox`). Kitchen
creates this directory with mode 0700. Use an absolute path under a trusted
parent with simple directory names, without spaces or shell metacharacters.
Use a separate directory for each concurrent instance. Each converge creates
a fresh `site.pp` and leaves it on the guest. Before replacing an existing
file and again before apply, Kitchen requires a regular file owned by the
transport user with mode 0600 and exactly one link. It refuses symlinks.

Run `bundle exec kitchen converge` with the plugin in the host bundle.
[OpenVox detailed exit codes](https://docs.openvoxproject.org/openvox/latest/services_apply_standalone.html)
0 (unchanged) and 2 (changed) succeed. Other codes fail the converge.

## Test the candidate

CI pins [Core PR #2222](https://github.com/test-kitchen/test-kitchen/pull/2222)
at `79755792ea7881ba7a6376039b588d3814b86282`. Use an absolute path to a
checkout of that commit. From this repository with Ruby 4.0, Bundler,
Docker, Bash and OpenSSH available, run the following commands. On macOS,
the two local staging specs also need GNU `gstat` from coreutils.

```sh
export KITCHEN_PATH=/absolute/path/to/test-kitchen
bundle install
bundle exec rspec
test/converge
```

Core still identifies itself as 4.3.0. With `KITCHEN_PATH` set, Bundler uses
that checkout directly. The fixture installs the built gem in a temporary
directory with dependency resolution disabled and loads its installed files
against the checkout. The gemspec requires Test Kitchen `~> 5.0` for normal
installation.

The fixture uses the [example Kitchen project](examples/kitchen.yml) and
[manifest](examples/site.pp) with a disposable container, a loopback SSH
port and a temporary key. It checks the uploaded bytes, the managed file
after two converges, failure propagation and rejection of hard links,
symlinks and insecure file permissions. It removes the temporary project
and attempts to remove the container on exit.

## Licence

[Apache License 2.0](LICENSE)
