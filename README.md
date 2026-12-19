# Habr Ansible Collection

This repository contains the **Habr Ansible Collection**, providing reusable roles,
plugins, and modules for managing Linux hosts and infrastructure services.

## Requirements

- ansible-core >= 2.16.0

## Installation

Install the collection via `requirements.yml`:

```yaml
collections:
  - name: habr.linuxhost
    source: git+https://github.com/habralab/habr-ansible-collection.git
    type: git
    version: main
```

Or directly from CLI:

```bash
ansible-galaxy collection install git+https://github.com/habralab/habr-ansible-collection.git
```

## Available Roles

Detailed documentation for each role is available in its respective `roles/<name>/README.md`.

Some roles may also include a role-local `DEVELOPMENT.md` with internal design notes and contributor guidance for that specific role.

- `apt_repo`: Helper role to manage APT repositories (supports legacy lists and deb822 sources).
- `bird`: Installs BIRD 3, optionally renders its configuration, and manages the packaged systemd unit.
- `clickhouse`: Installs exact ClickHouse Server packages, manages native config fragments, and optionally manages local ClickHouse Keeper.
- `dell_openmanage`: Configures Dell OpenManage iSM APT repository and installs Dell iSM packages.
- `dnsdist`: Installs the dnsdist package, manages its systemd service, and optionally deploys validated Lua configuration.
- `docker`: Installs Docker Engine from Docker's official APT repository and manages a baseline daemon configuration.
- `garagehq`: Installs and configures [Garage](https://garagehq.deuxfleurs.fr/) S3-compatible storage.
- `geoip_maxmind`: Installs `geoipupdate` and manages MaxMind GeoIP databases without consumer coupling.
- `golang`: Installs Go packages and optionally manages the Longsleep Go Backports PPA.
- `haproxy`: Installs HAProxy and configures modular `conf.d` directory structure.
- `hostname`: Manages the persistent Ubuntu hostname and cloud-init preservation.
- `locale`: Declarative management of generated system locales and default `LANG`.
- `manticore`: Installs Manticore Search from APT and manages its service, optional validated configuration, and dictionary files.
- `manticore_exporter`: Installs and runs a checksum-verified Manticore Search Prometheus exporter.
- `mariadb`: Installs and configures MariaDB Community Server from its upstream repository.
- `mariadb_assets`: Manages MariaDB databases and application accounts.
- `memcached`: Manages isolated named Memcached instances with a systemd
  template unit.
- `mongodb`: Installs MongoDB Community Server with optional replica-set bootstrap and application user management.
- `mongodb_assets`: Compatibility entry point for managing users on an existing MongoDB server.
- `netfilter`: Declarative `iptables` and `ipset` management via `netfilter-persistent`.
- `netplan`: Renders Netplan configuration and optionally applies network changes.
- `nginx`: Installs and configures Nginx using a layout-driven approach (Debian/Upstream).
- `nodejs`: Declarative system and user Node.js environments through Ubuntu, NodeSource or NVM.
- `otel_collector`: Installs and manages OpenTelemetry Collector Contrib from a verified official Debian package.
- `packages`: Declarative management of APT packages and .deb URLs.
- `php`: Installs and configures parallel PHP CLI and FPM versions from Ubuntu, the Ondrej PPA or Sury.
- `pdns_recursor`: Installs PowerDNS Recursor and optionally manages its native YAML configuration.
- `postgres`: Installs and configures a standalone PostgreSQL server from PGDG.
- `postgres_assets`: Manages PostgreSQL application roles, databases, and extensions.
- `pyenv`: Installs pinned per-user pyenv checkouts and exact CPython releases.
- `python_venv`: Creates application Python virtual environments with pinned dependencies.
- `qdrant`: Installs a pinned Qdrant Debian package and manages a systemd service with optional distributed startup.
- `redis`: Installs Redis Server and optional Sentinel without replacing package defaults.
- `signoz`: Installs pinned SigNoz Community Core and Collector archives as ordered native systemd services.
- `squid`: Installs Squid and optionally manages a validated native configuration drop-in.
- `ssh_authorized_keys`: Manages SSH public keys through catalogs, groups and per-user contracts.
- `systemd_logind`: Manages `systemd-logind` configuration and user lingering.
- `systemd_unit`: Declarative lifecycle management for one system or user unit.
- `systemd_units`: Iterates over declarative system and user unit lifecycles.
- `sysctl`: Manages a dedicated persistent sysctl file and the matching live kernel values.
- `timezone`: Declarative management of the system timezone.
- `ubuntu_apt_sources`: Manage Ubuntu archive and security sources.
- `users`: Declarative management of Linux users (UIDs, shells, groups).
- `wireguard`: Manage WireGuard profiles through the packaged wg-quick systemd units.

## Usage Example

Reference roles using FQCN:

```yaml
- name: Setup Web Server
  hosts: web_servers
  roles:
    - name: habr.linuxhost.users
      vars:
        users_list: [{ name: "web", groups: ["www-data"] }]
    - name: habr.linuxhost.nodejs
      vars:
        nodejs_environments:
          - name: "web-main"
            scope: "user"
            user: "web"
            state: "present"
            provider:
              type: "nvm"
            runtime:
              state: "present"
              version: "22"
```

## Principles

- **Idempotency**: Roles are designed to be safe to run repeatedly.
- **Explicit Scope**: Each role should define clear operational boundaries and documented non-goals.
- **Pragmatic Modeling**: Simple use cases should stay simple, but more complex infrastructure roles may use richer internal models when this reduces drift and improves operability.
- **Transparency**: Public role contracts belong in role `README.md`; implementation-specific design rules may live in role-local `DEVELOPMENT.md`.

This collection is maintained by **Habr infrastructure team**. For development guidelines, see [CONTRIBUTING.md](./CONTRIBUTING.md).
