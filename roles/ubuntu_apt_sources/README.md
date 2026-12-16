# Ubuntu APT sources

Manage `/etc/apt/sources.list.d/ubuntu.sources` on Ubuntu 24.04 (Noble) and
26.04 (Resolute), for amd64 and arm64. The role selects an archive and security
profile by release and architecture, then passes both stanzas to `apt_repo`.
Hosts without a matching profile are skipped.
Run the play as root or set `become: true`. Before writing, the role checks
enabled APT entries outside the managed file. It stops on targets that
duplicate the managed file or serve standard Ubuntu components from a
configured mirror or an archive at `/ubuntu/` or `/ubuntu-ports/`. Configured
mirrors are also checked for custom components listed in inventory. Reconcile
reported sources by hand, including any previous-release entries. The role
leaves other files in place.
Other custom mirror layouts may require a separate check.

## Inventory overrides

- `ubuntu_apt_sources_mirror`: Archive mirror URL.
- `ubuntu_apt_sources_ports_mirror`: Noble arm64 archive mirror URL; the generic archive override does not apply to this profile.
- `ubuntu_apt_sources_security_mirror`: Security mirror URL.
- `ubuntu_apt_sources_components`: Components enabled in both stanzas.
  Defaults to `main`, `universe`, `restricted`, and `multiverse`.

Each mirror defaults to the value in the selected profile. The profiles are
based on the `ubuntu.sources` files in the [official Ubuntu images][images]
`noble-20261214` and `resolute-20261123`.

[images]: https://hub.docker.com/_/ubuntu/
