# OpenTelemetry Collector Contrib

Installs a pinned official OpenTelemetry Collector Contrib Debian package and
manages its native configuration, runtime environment, state directories, and
upstream systemd service on Ubuntu 24.04.

## Package And Required Config

The role pins the official OpenTelemetry Collector Contrib `0.160.0`
`linux_amd64` artifact and its SHA-256 checksum by default. Consumers may
override the version and complete package mapping together. A non-empty native
configuration remains required, and validation happens before package or
target state mutation:

```yaml
otel_collector_version: "0.160.0"
otel_collector_package:
  url: >-
    https://github.com/open-telemetry/opentelemetry-collector-releases/releases/download/v0.160.0/otelcol-contrib_0.160.0_linux_amd64.deb
  checksum: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
  filename: "otelcol-contrib_0.160.0_linux_amd64.deb"
otel_collector_config:
  receivers:
    nop: {}
  exporters:
    nop: {}
  service:
    pipelines:
      traces:
        receivers:
          - nop
        exporters:
          - nop
```

The example checksum is intentionally synthetic; when overriding the pinned
default, replace it with the checksum published for the selected official
release. `url` may point either to the upstream release or to an internal
mirror containing the identical artifact; it does not need to use the upstream
hostname or preserve the upstream URL path. The explicitly declared `filename`
must still match the selected version and the checksum must be an exact SHA-256
value. Floating or `latest` artifacts are rejected. The complete structured
mapping is passed to `habr.linuxhost.packages`, which exclusively owns download,
SHA-256 verification, target caching, and APT installation.

`otel_collector_config` is serialized as native YAML without interpreting or
augmenting the Collector schema. Receivers, processors, exporters, connectors,
extensions, and service pipelines supported by the installed release can be
used directly.

## Runtime Environment

`otel_collector_environment` defaults to `{}` and accepts single-line string
values:

```yaml
otel_collector_environment:
  SYNTHETIC_TOKEN: "replace-from-consumer-secret-source"
```

The role never reads controller environment variables and knows no secret
names. Consumers must source secrets through their own inventory workflow.
The target environment file is root-owned with mode `0600`; secret-bearing
rendering and validation output are hidden. `OTELCOL_OPTIONS` is reserved for
the package unit's required config-path argument.

## State Directories

The package already creates `/var/lib/otelcol-contrib`, owned by
`otelcol-contrib:otelcol-contrib` with mode `0750`. Declare only additional
directories needed by the native configuration:

```yaml
otel_collector_state_directories:
  - path: /var/lib/otelcol-contrib/example-state
    owner: otelcol-contrib
    group: otelcol-contrib
    mode: "0750"
```

Every entry requires exactly `path`, `owner`, `group`, and `mode`.

## Service Lifecycle And Validation

```yaml
otel_collector_service_enabled: true
otel_collector_service_state: started  # started or stopped
```

The role uses `otelcol-contrib.service` from the official package. It does not
create a unit or drop-in. Configuration is validated with:

```text
/usr/bin/otelcol-contrib validate --config=/etc/otelcol-contrib/config.yaml
```

Config/environment changes notify a restart. The new effective configuration
is validated first; failure stops the play before handlers are flushed, so an
already running process is not restarted with invalid input. An unchanged run
does not restart the service.

The official package maintainer script enables its unit and, when a config file
already exists, may restart it during package installation or upgrade. That
upstream package action occurs inside APT rather than the role's artifact-change
handler; the role subsequently validates its managed config and converges the
requested service lifecycle. Include this package-upgrade behavior in the live
Ubuntu validation plan.

## Upstream Package Layout

- binary: `/usr/bin/otelcol-contrib`
- config: `/etc/otelcol-contrib/config.yaml`
- environment: `/etc/otelcol-contrib/otelcol-contrib.conf`
- unit: `/lib/systemd/system/otelcol-contrib.service`
- runtime user/group: `otelcol-contrib:otelcol-contrib`
- package data directory: `/var/lib/otelcol-contrib`

These paths were verified against the official v0.160.0 Debian artifact. They
are implementation constants rather than a second public layout abstraction.

## Check Mode

Contract validation always runs. If the binary is already installed, Ansible
can predict file and lifecycle changes, but it cannot validate candidate bytes
that check mode did not write; restart is suppressed. On a fresh host, the
verified package role reports pending installation, while config validation
and service management wait for a normal run to provide the binary and unit.

## Tags

- `otel_collector`
- `otel_collector_packages`
- `otel_collector_config`
- `otel_collector_service`
- delegated package tags: `packages`, `apt`, `deb`
- service tag: `systemd`

## Non-goals

- Modeling, modifying, or supplying defaults for Collector components and
  pipelines.
- Choosing telemetry destinations, endpoints, credentials, scrape policy,
  retry policy, or queue policy.
- Installing telemetry servers or backends.
- Adding health-check or persistent-storage extensions automatically.
- Creating a replacement systemd unit, firewall rules, or rollout workflow.
