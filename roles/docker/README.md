# Docker

Installs and performs baseline configuration of the current stable Docker
Engine release from Docker's official APT repository on Ubuntu 24.04 or 26.04 LTS.

## Scope

- Configure Docker's repository with a scoped signing key and Deb822 source;
  deprecated `apt-key` and the convenience script are not used.
- Install `docker-ce`, `docker-ce-cli`, `containerd.io`,
  `docker-buildx-plugin`, and `docker-compose-plugin`.
- Optionally render and validate `/etc/docker/daemon.json` before a
  change-triggered Docker restart.
- Enable and start `docker.service`.
- Optionally grant users access through the `docker` group.
- Verify the CLI, daemon, Compose v2 plugin, and initial container execution.

The role supports Ubuntu 24.04 (`noble`) and 26.04 (`resolute`) on the `amd64`
and `arm64` architectures. It does not manage firewalls, Docker Swarm,
registries, rootless Docker, application containers, host hardening, or Docker's
TCP API.

## Variables

| Variable | Default | Purpose |
| --- | --- | --- |
| `docker_version` | `""` | Empty selects the stable APT candidate. Set an exact Docker APT version to pin `docker-ce` and `docker-ce-cli`. |
| `docker_repository_name` | `docker` | Deb822 source and keyring identifier. |
| `docker_repository_url` | Docker Ubuntu repository | Repository URL. |
| `docker_repository_key_url` | Docker Ubuntu signing key | Repository-scoped signing key URL. |
| `docker_repository_components` | `[stable]` | Enabled repository components. |
| `docker_repository_arch` | detected `amd64`/`arm64` | Docker repository architecture. |
| `docker_apt_cache_valid_time` | `3600` | Cache lifetime in seconds for the prerequisite APT update. |
| `docker_remove_conflicting_packages` | `false` | Explicitly allow removal of installed packages that conflict with Docker CE. |
| `docker_daemon_config_path` | `/etc/docker/daemon.json` | Managed daemon configuration path. |
| `docker_daemon_config` | `null` | Leave `daemon.json` untouched, or set a mapping to enable complete file ownership. |
| `docker_users` | `[]` | Existing users appended to the `docker` group. |
| `docker_smoke_test_enabled` | `true` | Enable the container smoke-test. |
| `docker_smoke_test_on_install_only` | `true` | Run the container smoke-test only when the Docker package task changes. |
| `docker_smoke_test_image` | `hello-world:latest` | Image pulled and executed by the smoke-test. |

With the default `docker_daemon_config: null`, the role does not create, read,
or change `daemon.json`. Setting any mapping opts into complete ownership of
the file; no merge with existing JSON is attempted. An explicit `{}` therefore
manages the file as the valid JSON object `{}`.

The role runs `dockerd --validate` against a temporary candidate before
replacing the active file. This validates JSON and daemon options, but does not
inspect additional flags in the effective systemd unit. Docker rejects options
duplicated between `daemon.json` and daemon CLI flags at startup, so consumers
with customized Docker units must avoid such duplication. A changed file
notifies the restart handler; unchanged configuration does not restart Docker.

The default unpinned package state uses normal Ansible `apt` semantics:
already-installed packages are not upgraded merely because a newer candidate
exists. To pin Docker Engine and CLI, use the exact version string published
by the repository:

```yaml
docker_version: "5:29.8.0-1~ubuntu.24.04~noble"
```

## Example

```yaml
- name: Install Docker Engine
  hosts: docker_hosts
  become: true
  roles:
    - role: habr.linuxhost.docker
      vars:
        docker_daemon_config:
          live-restore: true
          log-level: warn
        docker_users:
          - deploy
```

Membership in the `docker` group grants root-equivalent privileges. Add only
trusted users; they must start a new login session before the new membership
is effective.

## Conflicting Packages

Docker CE conflicts with distribution-provided Docker packages and with the
standalone `containerd`/`runc` packages. The role detects the conflict and
fails safely by default. After reviewing the host, set
`docker_remove_conflicting_packages: true` to permit removal. Docker data under
`/var/lib/docker` is not removed.

## Verification and Check Mode

Every normal run executes `docker version` (which contacts the daemon) and
`docker compose version` without reporting changes. By default, when Docker
packages are initially installed or otherwise changed, the role also pulls
`hello-world:latest` and runs it with `--rm`. The exited container is removed;
the downloaded image is retained to avoid unnecessary destructive cleanup.

On a fresh host without `python3-debian` or the managed Docker Deb822 source,
check mode validates the public contract and predicts prerequisite/repository
changes. It then skips Docker package installation with an informational
message because APT cannot resolve those packages until the repository exists.
Package changes are therefore not fully predicted on that first check-mode
run. Runtime validation and CLI/container checks require installed binaries
and a running daemon, so they are also skipped in check mode. Group membership
is evaluated in check mode once the `docker` group exists.

## Tags

- `docker`
- `docker_repository`
- `docker_packages`
- `docker_config`
- `docker_service`
- `docker_users`
- `docker_verify`
- `apt`
- `systemd`

## Upstream Documentation

- https://docs.docker.com/engine/install/ubuntu/
- https://docs.docker.com/reference/cli/dockerd/
- https://docs.docker.com/engine/install/linux-postinstall/
