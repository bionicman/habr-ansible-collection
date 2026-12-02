# Vector Agent

Install a pinned official Vector DEB and run a file → VRL remap → Kafka
pipeline on Ubuntu 24.04 amd64. The role owns `/etc/vector/vector.toml`, a
systemd override, the `vector` user's supplementary groups, and the Vector
data directory. It does not own input logs, Kafka, or the package's systemd
unit.

## Required inputs

Set non-empty `vector_agent_log_paths`, `vector_agent_transform_source`,
`vector_agent_kafka_bootstrap_servers`, and `vector_agent_kafka_topic`. Input
paths must be readable by the `vector` user, including traversal of parent
directories. The role checks readability with `runuser` before starting the
service. It does not change log ownership or mode.

```yaml
vector_agent_log_paths:
  - /var/log/myapp/access.json
vector_agent_transform_source: |
  . = parse_json!(.message)
  .host = get_hostname!()
  .message = encode_json(.)
vector_agent_kafka_bootstrap_servers:
  - broker.example.invalid:9092
vector_agent_kafka_topic: access-events
```

The role's default component names are `file_in`, `remap`, and `kafka_out`.
`vector_agent_source_name`, `vector_agent_transform_name`, and
`vector_agent_sink_name` can rename them. The VRL body is wholly supplied by
the consumer. The default template manages one file/remap/Kafka pipeline.
For a different topology, set `vector_agent_config_template` to a custom
Jinja template; the same package, ownership, validation, and systemd lifecycle
still apply.

## Defaults and package

`defaults/main.yml` is authoritative. The pinned Vector version is `0.42.0`
(`0.42.0-1` DEB). The official `amd64` package URL is derived from these
values and its SHA-256 is pinned in `vector_agent_package_checksum`. When
changing version, set the matching official URL, architecture, and SHA-256.
The role rejects an empty or malformed checksum. It downloads the package to
`/var/cache/vector-agent` only when the requested package version is absent,
then uses `apt deb` with `policy_rc_d: 101` to prevent package scripts from
starting or restarting Vector with an unreviewed configuration. It does not
configure an APT repository or select `latest`. An installed older version is
upgraded to the requested pinned version. An installed newer version causes a
clear failure before package or configuration changes; implicit downgrades are
not performed. After installation, the role re-reads package facts and refuses
to continue unless the exact requested version is installed.

Other defaults: configuration `/etc/vector/vector.toml`, data
`/var/lib/vector`, supplemental group `adm`, `read_from: end`, glob cooldown
200 ms, Kafka compression `lz4`, batch timeout 1 s, and batch limit 1000.
These are all overridable under the `vector_agent_` prefix. `read_from: end`
avoids importing earlier lines on a new installation; existing checkpoints
remain in the data directory and take precedence on subsequent runs. The
role never deletes checkpoints or clears the data directory.

The package's `vector.service` is kept. A drop-in sets explicit `ExecStart`,
`ExecStartPre`, and `ExecReload` commands for the managed config path. Config
changes are validated atomically with `vector validate --skip-healthchecks
--config-toml <candidate>` before the working file is replaced. The explicit
TOML flag handles Ansible's extensionless temporary file. `--skip-healthchecks`
avoids Kafka connectivity while retaining component and VRL compilation
checks; Vector 0.42.0's `--no-environment` validation can miss VRL errors.
The systemd drop-in uses `--no-environment` as a startup check. Changed
package, config, drop-in, or user
groups restart the service after validation; unchanged runs do not restart it.

## Check mode

On an installed host, `--check --diff` predicts config and service changes.
On a new host, the binary and directories do not exist; the role prints the
rendered candidate configuration but skips binary validation, ownership work
requiring the absent user, and service operations. If the config or systemd
override directory is absent on an installed host, check mode reports the
pending work and skips placement until a real run creates the parent directory.
An installed older package is reported as pending upgrade; config validation
and service prediction wait for the requested version. A real run is required to
verify package scripts, runtime log access, Kafka delivery, and idempotency.

After managing the `vector` user's groups, the role checks every configured
input path with `runuser -u vector -- test -r` before replacing a working
configuration. This check also requires traversal access to parent directories.

```yaml
- hosts: log_agents
  become: true
  roles:
    - role: habr.linuxhost.vector_agent
      tags: [vector_agent]
```
