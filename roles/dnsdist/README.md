# dnsdist

Install dnsdist from the host's configured APT sources and manage the
package-provided `dnsdist.service` on Ubuntu.

## Variables

| Variable | Default | Behavior |
| --- | --- | --- |
| `dnsdist_package` | `dnsdist` | Accepts the package name or `dnsdist=<complete Debian version>`. APT installs with `state: present` and suppresses recommended packages and package-triggered service actions. |
| `dnsdist_configuration` | `null` | Supply a complete native Lua configuration to manage `/etc/dnsdist/dnsdist.conf`. A null value leaves the file under its existing ownership. |
| `dnsdist_service_manage` | `true` | The role enables and starts the packaged unit. A package or managed configuration change triggers a restart of a running service. Set to `false` to leave service lifecycle to the caller. |

The role validates changed configuration with
`/usr/bin/dnsdist --check-config -C` before installing it as
`root:_dnsdist` with mode `0640`. Configuration logs and diffs are hidden.
Keep credentials in Ansible Vault or another secret store. Use absolute paths
for external files referenced by managed configuration so they resolve when
validation runs on the temporary candidate.

Set up the APT source and any package preferences before running the role.
Hosts with a custom service command should keep config ownership external
unless the service reads `/etc/dnsdist/dnsdist.conf`.

In check mode, an installed package allows the role to predict file and
service changes. On first install, check mode predicts the package change
and defers configuration and service tasks until the package is installed.
Candidate Lua validation runs during application, after Ansible writes it to
a temporary file.
