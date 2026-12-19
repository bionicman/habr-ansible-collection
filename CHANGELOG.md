# Changelog

## [Unreleased]

## [3.15.0] - 2026-12-19

### Added
- `mongodb`: Support MongoDB 9.0 packages on Ubuntu Jammy, Noble, and Resolute.

## [3.14.0] - 2026-12-18

### Added
- `netplan`: Manage native and legacy Netplan configuration on Ubuntu Jammy, Noble, and Resolute. Back up the managed file and restore it if generation fails.

## [3.13.0] - 2026-12-17

### Added
- `bird`: Install BIRD 3 from CZ.NIC and optionally deploy a validated configuration from native routing options.

## [3.12.1] - 2026-12-17

### Fixed
- `squid`: Allow the standalone OpenSSL Squid package on Ubuntu Noble.

## [3.12.0] - 2026-12-17

### Added
- `wireguard`: Manage WireGuard interfaces, peers, and explicit retirements through the packaged wg-quick units.

### Fixed
- `docker`: Allow check mode on fresh hosts with a configured `docker_users` list.

## [3.11.0] - 2026-12-16

### Added
- `apt_repo`: Manage multiple Deb822 stanzas in one APT source file.
- `ubuntu_apt_sources`: Manage Ubuntu 24.04 and 26.04 archive and security mirrors with checks for overlapping sources.

## [3.10.0] - 2026-12-15

### Added
- `squid`: Manage native forward-proxy listeners, access rules, and prehashed proxy credentials on Ubuntu.

## [3.9.0] - 2026-12-06

### Added
- `manticore`: Install the upstream Manticore Search bundle and optionally manage validated configuration and dictionary files.
- `manticore_exporter`: Install and run the standalone Prometheus exporter from a checksum-verified executable.

## [3.8.0] - 2026-11-27

### Added
- `pdns_recursor`: Install PowerDNS Recursor and manage a native YAML drop-in.
- `dnsdist`: Install dnsdist and validate its Lua configuration before deployment.

## [3.7.0] - 2026-11-22

### Added
- `golang`: Install APT packages and optionally manage the Longsleep Go
  Backports PPA on amd64 Ubuntu Focal, Jammy, Noble, and Resolute.

## [3.6.0] - 2026-11-21

### Added
- `nodejs`: Support the Ubuntu and NodeSource system providers on Ubuntu 26.04.

## [3.5.0] - 2026-11-11

### Added
- `docker`: Support the official Docker APT repository on Ubuntu 26.04.

### Fixed
- `redis`: Render an explicit empty `save` schedule as `save ""` to disable
  package-default snapshots.

## [3.4.0] - 2026-11-09

### Changed
- `haproxy`: Upgrade role-managed packages to the latest available APT
  candidate when the role runs, instead of leaving an older installed package.

## [3.3.0] - 2026-10-29

### Added
- `sysctl`: Manage a dedicated persistent sysctl file and its declared live
  kernel values, with ownership protection, normalized values, and contract
  tests.

## [3.2.0] - 2026-10-29

### Added
- `pyenv`: Install pinned per-user pyenv checkouts and exact CPython releases,
  with Ubuntu compatibility gates and validation of existing interpreters.
- `qdrant`: Support optional distributed startup with explicit advertised and
  bootstrap peer URIs, internal-auth validation, and cluster integration tests.
- `redis`: Support opt-in Redis-owned runtime configuration for safe
  `CONFIG REWRITE`, Sentinel announce settings, and discovered-master
  verification.

### Changed
- `redis`: Protect writable server and Sentinel state with private directories,
  restrictive file modes and service umasks, and verify the role of the master
  currently reported by Sentinel.

### Fixed
- `postgres`: Preserve line breaks between managed HBA records when Ansible
  trims template blocks.
- `redis`: Reject failed Sentinel discovery and non-master `ROLE` replies, and
  preserve fresh-state check mode before writable configuration files exist.
- `qdrant`: Reject empty managed API keys and invalid distributed peer URIs
  before service changes.

## [3.1.2] - 2026-10-23

### Added
- `php`: Support the direct Sury repository on Ubuntu Jammy, Noble and Resolute
  through the existing repository helper, without changing package installation
  or service management and without adding APT preferences.

## [3.1.1] - 2026-10-18

### Added
- `nginx`: Support opt-in relative redirects in declarative virtual hosts.

## [3.1.0] - 2026-10-16

### Added
- `signoz`: Install checksum-pinned SigNoz Core/UI and SigNoz OTel Collector
  release trees, manage native systemd services and configuration, and order
  upstream ClickHouse migrations for fresh and same-version convergence.
- `clickhouse`: Install an exact official ClickHouse package set, manage
  validation-gated native Server/users fragments and the package Server unit,
  and optionally manage standalone local Keeper from explicit native config.
- `otel_collector`: Install a pinned verified OpenTelemetry Collector Contrib
  Debian package and manage native config, environment, state directories,
  validation-gated restart, and the upstream systemd service.
- `docker`: Install Docker Engine from the official APT repository, manage a
  validated daemon configuration, and declare service and user access.
- `memcached`: Manage isolated named instances through a systemd template and
  validated per-instance configuration.
- `packages`: Download checksum-pinned `.deb` artifacts into a deterministic
  cache before installing them.
- `nginx`: Configure location response timeouts and internal-only locations.
- `php`: Retire explicitly declared legacy FPM pool files after materializing
  their managed replacements.
- `haproxy_sidecar`: Configure the HTTP log format.
- `redis`: Configure the Sentinel failover timeout.

### Fixed
- `clickhouse`: Converge executable UDF lifecycle and system-log retention
  state, metadata, and migration SQL.
- `signoz`: Preserve release-root permissions and render the Alertmanager
  environment correctly.
- `nginx`: Render location proxy headers, retain distinct location modifiers,
  coalesce repeated working-directory declarations, and preserve inherited
  server fields while removing an overridden default server.
- `memcached`: Preserve the established template-unit description during
  adoption to avoid a cosmetic restart.

## [3.0.0] - 2026-09-10

### Breaking Changes
- `nodejs`: Replace the `nodejs_runtimes` input and `nodejs_runtime_results`
  output with the environment-oriented `nodejs_environments` contract and
  `nodejs_environment_results` output.

### Added
- `nodejs`: Manage user-scoped NVM environments with either role-managed or
  externally managed Node.js runtimes.
- `nodejs`: Install system-scoped Node.js from the Ubuntu archive or an
  official NodeSource major channel, and support multiple user NVM
  environments alongside one system runtime.

### Fixed
- `apt_repo`: Avoid nested loop-variable collisions while managing repository
  signing keys.
- `postgres`: Handle HBA include directives and pending-restart settings
  without losing declared configuration.
- `redis`: Validate server configuration without executing the memory test
  during service reload handling.

## [2.4.0] - 2026-09-03

### Added
- `nginx`: Manage validated `limit_req_zone` declarations and an optional
  rejection status in the HTTP context, and render repeatable `limit_req`
  directives for bundled virtual servers and locations.

## [2.3.1] - 2026-08-31

### Fixed
- `postgres_assets`: Pass the administrative connection database to
  `community.postgresql.postgresql_db` through its supported `maintenance_db`
  parameter, allowing non-empty database contracts to converge.

## [2.3.0] - 2026-08-31

### Added
- `postgres`: Install PostgreSQL from PGDG, optionally own server and HBA
  configuration fragments, validate configuration before restart, and manage
  the service lifecycle. PostgreSQL 13 remains explicitly permitted as a
  temporary EOL compatibility exception.
- `postgres_assets`: Manage PostgreSQL application roles, databases, and
  extensions independently from server provisioning.
- `python_venv`: Create application virtual environments from explicit Python
  interpreters and install pinned inline or consumer-owned requirements.
- `qdrant`: Install a checksum-pinned official Debian package, optionally
  manage the configuration overlay, and run Qdrant as a systemd service.

### Changed
- `php`: Verify that required extensions are loaded and, when requested, match
  exact runtime versions for configured CLI and FPM installations.
- `redis`: Support the official Redis APT repository and exact package version
  selection for server and Sentinel packages.
- `systemd_unit`: Render and validate `PIDFile`, `LimitNOFILE`, `LimitNPROC`,
  and `LimitCORE` service directives from YAML models.
- `collection`: Declare the bounded `community.postgresql` dependency required
  by PostgreSQL asset management.
- `ci`: Connect the PHP, PostgreSQL, PostgreSQL assets, Python virtualenv,
  Qdrant, and Redis role tests to the top-level test runner.

### Fixed
- `postgres`: Reject invalid managed server and HBA configuration before a
  pending restart is applied.
- `python_venv`: Reject unknown declaration fields and existing environments
  created from a different source interpreter instead of silently retaining
  runtime drift.
- `ci`: Make Garage contract inspection safe for unrendered Jinja values and
  allow nginx tests to select the intended `ansible-playbook` executable.

## [2.2.1] - 2026-08-26

### Changed
- `garagehq`: Update the default Garage release from `2.1.0` to `2.3.0`.

### Fixed
- `garagehq`: Restart the managed service after binary upgrades and make
  fresh-host check mode complete without materializing dependent files.
- `garagehq`: Create the configured primary group explicitly before the
  service account.

## [2.2.0] - 2026-08-19

### Added
- `hostname`: Opt-in persistent Ubuntu hostname management with validated
  inventory fallback, cloud-init preservation, and cron restart handling.

## [2.1.0] - 2026-08-19

### Added
- `geoip_maxmind`: Install `geoipupdate`, manage MaxMind credentials and
  database editions, and bootstrap missing databases without nginx coupling.
- `mongodb`: Install MongoDB Community Server with optional authorization and
  single-member replica-set bootstrap.
- `mongodb_assets`: Manage MongoDB application users, role assignments, and
  authentication restrictions without creating or dropping application data.

### Changed
- `systemd_unit`: Manage unit drop-ins and render and validate timer units
  directly from the YAML model in both system and user scopes.
- `ssh_authorized_keys`: Optionally report and skip contracts for Unix users
  absent from a host during broad housekeeping passes.
- `collection`: Declare the `community.mongodb` dependency used by the MongoDB
  roles.

## [2.0.0] - 2026-08-14

### Breaking Changes
- Replace the standalone `nvm` role and `nvm_users` contract with the
  runtime-oriented `nodejs` role and `nodejs_runtimes` contract.
- Rename the `logind` role to `systemd_logind` and
  `logind_linger_users` to `systemd_logind_linger_users`.

### Added
- `nodejs`: Provision user-scoped NVM/Node.js runtimes and runtime-bound npm
  packages, exposing resolved executable paths for downstream automation.
- `systemd_unit` and `systemd_units`: Manage declarative system and user unit
  files, lifecycle operations, daemon reloads, and multi-unit iteration.
- `ssh_authorized_keys`: Compose authorized keys from catalogs, groups, direct
  entries, and per-user overlays.
- `nginx`: Add data-driven package, layout, drop-in, virtual host, upstream,
  cache, map, geo, authentication, FastCGI, and logrotate management.
- `mariadb`: Install and configure MariaDB Community Server.
- `mariadb_assets`: Manage MariaDB databases and application accounts.
- `php`: Install and configure parallel PHP CLI and FPM versions.
- `redis`: Manage Redis Server and optional Sentinel while preserving package
  defaults.

### Changed
- `apt_repo`: Use modern repository key handling while isolating legacy
  `apt-key` compatibility and making repository cleanup reliable.
- `haproxy`: Add optional global `tune.bufsize` configuration.
- `netfilter`: Require explicit permission before replacing UFW and extend
  package support to newer Ubuntu releases.
- `users`: Support explicit user home directories.
- `locale`, `packages`, `timezone`, and `users`: Declare Ubuntu Resolute
  support.
- `ci`: Add top-level lint and role-test entry points across Ansible core
  2.16 through 2.20.
- `collection`: Declare bounded dependencies on `ansible.mariadb`,
  `ansible.posix`, and `community.general`.

### Fixed
- `locale`: Preserve the distribution-managed mode when `/etc/default/locale`
  is a symlink.

## [1.9.0] - 2026-05-20

### Added
- Production-ready role: `dell_openmanage`:
  - Configure Dell OpenManage community APT repositories for Dell iSM.
  - Select the repository by PowerEdge generation and Ubuntu release.
  - Install `dcism` and manage `dcismeng.service`.
  - Document the supported release matrix against Dell repository availability data.

## [1.8.0] - 2026-05-15

### Added
- `users`: Support removing user home directories and mail spools via `remove: true`.

## [1.7.1] - 2026-03-25

### Fixed
- `locale`: Skip runtime locale availability post-checks in `check_mode`.

## [1.7.0] - 2026-03-25

### Added
- `locale`: Add a declarative role for managing generated locales and default `LANG`.
- `timezone`: Add a declarative role for managing the system timezone.

### Changed
- `docs`: Refine collection contribution guidance and role development notes.

## [1.6.0] - 2026-03-06

### Added
- `apt_repo`: Support for "flat" repositories (automatically detected by a trailing slash in the `suite` parameter).

### Changed
- `apt_repo`: Internal refactoring. Moved complex Jinja2 formatting to `vars/main.yaml` for better maintainability and readability.
- `apt_repo`: Improved GPG key and architecture string construction for both legacy and deb822 formats.

### Fixed
- `ci`: Updated collection build ignore list to exclude unnecessary metadata from the artifact.

## [1.5.1] - 2026-03-02

### Fixed
- `haproxy_sidecar`: Fix HAProxy syntax error by removing spaces in `expect status` lists.

## [1.5.0] - 2026-03-02

### Added
- Production-ready role: `haproxy_sidecar`:
  - Introduce `conf.d` based sidecar provisioning for HAProxy on the loopback interface.
  - Add dynamic template for `50-<service>.cfg` generation.
  - Implement automated cleanup of orphaned sidecar configurations.
  - Add default fallback timers for health checks.
  - Add comprehensive documentation with real-world examples.
- `haproxy`: Add native stats and Prometheus metrics support.
  - Introduce `haproxy_stats_*` variables to `defaults/main.yml`.
  - Deploy `10-stats.cfg` into `conf.d` when `haproxy_stats_enabled: true`.
  - Ensure idempotent removal of stats config when disabled.

## [1.4.0] - 2026-03-02

### Added
- Production-ready role: `haproxy`:
  - Install HAProxy from upstream PPA with dynamic version mapping based on Ubuntu release.
  - Idempotent `conf.d` directory support for modular sidecar configurations.
  - Standardized base configuration aligned with upstream Ubuntu packages.

### Fixed
- `apt_repo`: Replaced top-level `ansible_distribution_*` variables with explicit `ansible_facts` dictionary.

## [1.3.0] - 2026-02-24

### Added
- Production-ready role: `apt_repo`:
  - Helper role to manage legacy and deb822 APT repositories.
- Production-ready role: `packages`:
  - Base utility role for declarative management of APT packages and .deb URLs.
  - Integrates with the new `apt_repo` role for custom repository configuration.
- Production-ready role: `logind`:
  - Manage `systemd-logind` user lingering.
  - Utilizes `loginctl` with `creates/removes` for immediate D-Bus activation and idempotency.

### Changed
- `core`: Lowered minimum required `ansible-core` version to `>= 2.16.0`.
- `docs`: Consolidated documentation into `README.md` and `CONTRIBUTING.md`.
- `ci`: Implemented `tox` test matrix for automated linting across Ansible core versions 2.16 through 2.20.

### Fixed
- `nvm`: Resolved `ansible-lint` `name[template]` violations.
- `users`: Added Xenial and Bionic to supported Ubuntu versions in role metadata.

## [1.2.1] - 2026-02-20

### Fixed
- `nvm`: Suppress Git diff output during repository cloning to reduce task noise in playbooks.

## [1.2.0] - 2026-02-20

### Added
- Production-ready role: `users`:
  - Declarative management of system and normal Linux users via a unified list.
  - Configuration of UID, shell, home directories, and group memberships.
  - Safe, idempotent password hash assignment.
- Production-ready role: `nvm`:
  - Git-based Node Version Manager (NVM) installation for a specified list of users.
  - Configurable shell environment initialization (`.bashrc` by default).
  - Support for specifying different NVM versions per user.
  - Full `check_mode` support and strict user existence validation.

### Fixed
- `netfilter`: Prevent systemd race condition for legacy ipset unit by flushing handlers immediately after unit creation.

## [1.1.0] - 2026-02-19

### Added
- Production-ready role: `netfilter`:
  - Installation of `netfilter-persistent`, `iptables-persistent`, and `ipset-persistent`.
  - Declarative configuration of `ipsets` and `iptables` rulesets for IPv4 and IPv6.
  - Systemd fallback mechanism for `ipset` loading on legacy distributions (Xenial, Bionic).
  - Granular handling of package availability across different Ubuntu releases.

## [1.0.0] - 2025-12-26

### Added
- First production-ready role: `garagehq`:
  - Installation and systemd management of Garage HQ server.
  - Secure, idempotent configuration management using `garage.toml`.
  - RPC secret handling via `rpc_secret_file` with safe defaults.
- Role-level documentation and inclusion in roles index.
- Release workflow and roles documentation (`docs/release.md`, `docs/roles.md`).

## [0.0.1] - 2025-12-24

### Added
- Initial Ansible collection skeleton.
- `galaxy.yml` with metadata, tags, and licensing.
- Runtime compatibility declaration (`ansible-core >= 2.18.0`).
- Base repository structure (`roles/`, `plugins/`, `docs/`).
- MIT license and project README.
- ansible-lint configuration aligned with production profile.
