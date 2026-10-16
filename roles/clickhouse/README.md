# ClickHouse

Installs an exact ClickHouse Debian package set from the official repository
and manages native ClickHouse Server configuration, users configuration, the
package-provided Server service, and optionally a local package-provided
ClickHouse Keeper service on Ubuntu 24.04 amd64.

The role contains no cluster, shard, replica, listener, network, user,
credential, or Keeper topology policy.

## Required contract

Both the Debian version and native Server configuration are required:

```yaml
clickhouse_version: "25.12.5.44"
clickhouse_server_config:
  listen_host:
    - 127.0.0.1
  tcp_port: 9000
  http_port: 8123
```

`clickhouse_version` is the exact APT/Debian version, not only the upstream
three-component version. Floating values, wildcards, and `latest` are rejected.
The role asks `habr.linuxhost.packages` to install these exact versions:

- `clickhouse-common-static=<version>`
- `clickhouse-server=<version>`
- `clickhouse-client=<version>`

The package set is then checked with `dpkg-query`, and Server/client version
output must contain the requested version. The official `stable` repository is
only a source; the consumer remains responsible for version policy.

## Server configuration

`clickhouse_server_config` is serialized without schema-specific augmentation
to `/etc/clickhouse-server/config.d/90-habr-clickhouse.yaml`. It can express
native ClickHouse settings such as `remote_servers`, `zookeeper`,
`distributed_ddl`, and `macros`, including YAML sequences for repeated native
elements. The package-owned `/etc/clickhouse-server/config.xml` is preserved.

Example consumer-defined cluster settings:

```yaml
clickhouse_server_config:
  listen_host: [127.0.0.1]
  tcp_port: 9000
  remote_servers:
    example_analytics:
      shard:
        - replica:
            - host: ch-example-01.internal
              port: 9000
  zookeeper:
    node:
      - host: keeper-example-01.internal
        port: 9181
  distributed_ddl:
    path: /clickhouse/example/task_queue/ddl
  macros:
    shard: "01"
    replica: "01"
```

Every value in that example is consumer policy, not a role default.

## System-log retention policy

ClickHouse's high-volume system logs are useful operational evidence, but an
unbounded default can consume material disk space. The role therefore adds a
separate, later native fragment at
`/etc/clickhouse-server/config.d/91-habr-clickhouse-system-logs.yaml`.
`clickhouse_server_config` remains the complete consumer-owned Server mapping;
the dedicated system-log fragment is merged after it and is authoritative for
every log named in the role policy. Normal Server settings and system-log names
not named by either policy remain untouched.

| System log | Default |
| --- | --- |
| `query_log` | enabled, 30d |
| `metric_log` | enabled, 14d |
| `part_log` | enabled, 30d |
| `aggregated_zookeeper_log` | enabled, 30d |
| `processors_profile_log` | enabled, 30d |
| `zookeeper_connection_log` | enabled, 30d |
| `trace_log` | disabled |
| `asynchronous_metric_log` | disabled |
| `text_log` | disabled |

The public override mapping is intentionally empty by default; it is combined
recursively with the role's policy, so an override of one table does not erase
the other defaults:

```yaml
clickhouse_system_logs:
  query_log:
    ttl: event_date + INTERVAL 45 DAY DELETE
  trace_log:
    enabled: true
  part_log:
    enabled: false
```

Every entry supports only boolean `enabled` and optional non-empty native `ttl`
keys; unknown per-log keys fail validation. The role deliberately treats the
TTL expression as ClickHouse SQL rather than trying to parse it. A
default-disabled log can be re-enabled with `enabled: true`; omitting its `ttl`
inherits the upstream table-layout defaults. A disabled log renders the native
YAML equivalent of `remove="remove"`:

```yaml
trace_log:
  "@remove": remove
```

Set `clickhouse_system_logs_manage: false` to remove only this role-owned
fragment and completely opt out of the policy. It neither deletes system-log
tables nor changes unlisted upstream logs. When both interfaces name the same
log, the dedicated policy wins because its `91-...` fragment follows the
consumer's `90-habr-clickhouse.yaml` fragment in ClickHouse's lexicographic
native merge order.

### Existing system-log tables

ClickHouse 25.12 compares the full generated `CREATE TABLE` for a system log
at startup. A TTL-only config change can therefore otherwise rename an existing
table to `query_log_0` (and create a new table). To avoid that lifecycle, on a
pre-existing installation the role uses the already documented
`clickhouse_server_readiness` connection before the Server restart and runs
idempotent-on-policy-change table metadata migration. For an enabled policy
entry with `ttl`, it first verifies the table exists through `system.tables`
and then runs `ALTER TABLE system.<log> MODIFY TTL ...`. For an enabled entry
without `ttl`, it first inspects that table's
`system.tables.create_table_query` and runs
`ALTER TABLE system.<log> REMOVE TTL` only when the existing table
has a table-level TTL clause. ClickHouse 25.12 exposes no dedicated table-TTL
catalog column, so the latter check recognizes the generated post-`ENGINE` TTL
clause; it is intentionally limited to the upstream system-log table
definitions supported by this role. The configured account must be able to read
`system.tables` and alter the corresponding system tables; without readiness
connection settings the role fails before it writes/restarts the changed policy.

The role records only its applied policy fingerprint under
`/var/lib/habr-clickhouse/`; it uses this to avoid repeating the ALTER on an
unchanged run. It commits a new fingerprint only after effective Server
configuration parsing, handler restart, and package-service convergence; for a
started Server with readiness configured, readiness must also succeed first.
It never runs `MATERIALIZE TTL`, `DROP`, or `TRUNCATE` for a system-log table.
Thus the ALTER changes table metadata and normal background TTL processing may
later expire rows under the declared retention policy, but the role does not
force an immediate expensive mutation. Disabling a log only stops future
logging; its existing table and historical data are retained.

## Users, profiles, and quotas

`clickhouse_users_config` defaults to `{}` and is serialized to the separate
role-owned `/etc/clickhouse-server/users.d/90-habr-clickhouse-users.yaml`.
Use the native configuration shape for `users`, authentication fields,
networks, profiles, quotas, access-management settings, and supported grants:

```yaml
clickhouse_users_config:
  profiles:
    reporting:
      readonly: 1
  quotas:
    reporting: {}
  users:
    report_reader:
      # Synthetic example only; supply the real hash from the consumer vault.
      password_sha256_hex: "0000000000000000000000000000000000000000000000000000000000000000"
      networks:
        ip: [127.0.0.1/32]
      profile: reporting
      quota: reporting
      access_management: 0
```

The role does not read controller environment variables. Consumers must source
secrets through their own inventory/secret workflow. Server and users rendering
and parser output use `no_log`; both files are `root:clickhouse` mode `0640`.

## Executable UDFs

`clickhouse_executable_udfs` defaults to `[]`. A non-empty list opts into
artifact and function-definition ownership for exactly the listed entries:

```yaml
clickhouse_executable_udfs:
  - name: syntheticQuantile
    artifact:
      url: https://downloads.example.invalid/synthetic-quantile/v1.0.0/udf.tar.gz
      checksum: sha256:0000000000000000000000000000000000000000000000000000000000000000
    archive_member: synthetic-quantile
    executable_name: syntheticQuantile
    function_config:
      function:
        name: syntheticQuantile
        type: executable
        command: ./syntheticQuantile
        format: CSV
        argument:
          - name: values
            type: Array(Float64)
          - name: quantile
            type: Float64
        return_type: Float64
```

`function_config` is the complete native ClickHouse executable-function
document. It must contain exactly one top-level `function` mapping whose `name`
equals the entry name, whose type is `executable` or `executable_pool`, and
whose command invokes the declared `executable_name`. Other native function
fields pass through unchanged; the role does not expose one variable per
ClickHouse field. The XML-shaped `functions.function` nesting is not accepted
for YAML function documents.

Each artifact requires an exact URL and `sha256:` checksum. The role caches the
verified archive under `/var/cache/habr-clickhouse/udf/`, extracts only the
requested safe relative member into a temporary directory, and installs it as
`/var/lib/clickhouse/user_scripts/<executable_name>` with `root:clickhouse`
ownership and mode `0750`. A state marker includes the artifact checksum,
member, destination name, and installed executable checksum, so an unchanged
run does not extract or install again and local executable drift is repaired.
When executable UDFs are declared, the role creates and manages
`/var/lib/clickhouse/user_scripts` as `clickhouse:clickhouse` mode `0750`
before installing their binaries.

Function documents are written beside the package main config as
`/etc/clickhouse-server/90-habr-clickhouse-<name>_function.yaml`. This matches
the package's `*_function.*ml` loader. Candidate YAML and the effective Server
config are parsed before service lifecycle continues. ClickHouse watches these
function documents and reloads changed definitions; neither an executable nor
a function-document change restarts Server, and UDF work never notifies Keeper.
When an executable changes without a document content change, the role updates
the document mtime so the loader refreshes it.

Optional registration verification is enabled with:

```yaml
clickhouse_executable_udf_runtime_verification: true
```

It reuses the host, port, authentication, TLS, and retry settings from
`clickhouse_server_readiness` and waits until every declared name appears in
`system.functions`. Exhausting retries because the client fails, the query
returns unexpected output, or fewer functions are registered fails the play.
This checks discovery only; it deliberately does not call functions whose
arguments and side effects are consumer-specific.

The role owns only files named by current explicit entries. It never scans or
cleans `user_scripts`, never removes foreign function definitions, and does not
garbage-collect files for entries removed from the list. That cleanup remains
an explicit operator migration.

SigNoz's `histogramQuantile` from `histogram-quantile/v0.0.1` can be expressed
with this contract, but its version, URL, checksum, function signature, and
enablement are consumer policy and are not role defaults.

## Local Keeper ownership

`clickhouse_keeper_config: {}` means the role does not create a Keeper
fragment, inspect or change `clickhouse-keeper.service`, or perform Keeper
readiness. A non-empty mapping opts into all three.

The non-empty mapping must explicitly provide `keeper_server.server_id`,
`tcp_port`, `log_storage_path`, `snapshot_storage_path`, and a non-empty
`raft_configuration`. One-node and multi-node layouts use the same native
mapping; the role supplies no peers:

```yaml
clickhouse_keeper_config:
  listen_host: 127.0.0.1
  keeper_server:
    tcp_port: 9181
    server_id: 7
    log_storage_path: /var/lib/clickhouse/coordination/logs
    snapshot_storage_path: /var/lib/clickhouse/coordination/snapshots
    coordination_settings:
      operation_timeout_ms: 10000
      session_timeout_ms: 30000
    raft_configuration:
      server:
        - id: 7
          hostname: keeper-example-01.internal
          port: 9234
```

The role writes
`/etc/clickhouse-keeper/keeper_config.d/90-habr-clickhouse.yaml`. The official
package's main Keeper config contains an example singleton `keeper_server`, so
the rendered role fragment adds the native `@replace` attribute to the declared
`keeper_server`. This prevents package example peers from becoming hidden
topology while retaining the upstream fragment mechanism and main conffile.

For version `25.12.5.44`, `clickhouse-server` already provides the Keeper
binary, config, and unit and declares `Provides: clickhouse-keeper`. The separate
`clickhouse-keeper` package conflicts with `clickhouse-server` and is therefore
not installed.

## Services and restart isolation

```yaml
clickhouse_server_service_enabled: true
clickhouse_server_service_state: started
clickhouse_keeper_service_enabled: true
clickhouse_keeper_service_state: started
```

Only the package-provided `clickhouse-server.service` and
`clickhouse-keeper.service` are used. Server or users fragment changes notify
only the Server restart. Keeper fragment changes notify only the Keeper
restart. Executable UDF changes rely on ClickHouse's function loader and notify
neither handler. Candidate and merged configuration parsing runs before
handlers are flushed. If the requested service state is `stopped`, its handler
does not start it. An unchanged run does not notify either handler.

The role records installed package versions before APT convergence. An actual
version change also causes validation-gated restarts: Server always, and Keeper
only when local Keeper is managed. This is necessary because the audited
package maintainer script enables Server but does not restart running units.

Keeper is configured, started, and optionally checked before Server. Keeper
service variables have no effect while `clickhouse_keeper_config` is empty.

## Readiness

Readiness is explicit because listener and authentication values cannot safely
be inferred from arbitrary native config:

```yaml
clickhouse_server_readiness:
  host: 127.0.0.1
  port: 9000
  user: readiness
  password: "consumer-secret"
  database: default
  secure: false
  query: SELECT 1
  expected_output: "1"
  retries: 12
  delay: 5
  connect_timeout: 5

clickhouse_keeper_readiness:
  host: 127.0.0.1
  port: 9181
  retries: 12
  delay: 5
  connect_timeout: 5
```

An empty mapping disables the corresponding check. Server readiness uses the
installed `clickhouse-client`; Keeper readiness sends upstream's `ruok` 4lw
command and requires the `imok` response. `ruok` proves a healthy bound Keeper
process, not membership in or health of the complete Raft quorum.

## Validation limits

Candidate YAML and the effective merged configs are parsed with the installed
`clickhouse-extract-from-config` (`clickhouse extract-from-config`). Users are
parsed through its `--users` mode. Effective Keeper parsing also requires
`keeper_server.server_id`.

This invokes ClickHouse `ConfigProcessor`, so malformed YAML/XML, merge, and
include errors fail before a role handler restart. It is not a complete offline
Server/Keeper startup or semantic validator: unknown runtime settings, bind
errors, storage access, credentials, metadata loading, Keeper peer reachability,
and quorum behavior require startup/readiness/integration checks. If effective
parsing fails after a role-owned file was installed, the invalid file remains
for inspection but no role handler is flushed.

## Legacy migration preflight

The role never removes or overwrites foreign fragments and never cleans
`config.d` or `users.d`. Before package mutation it detects the stable filenames
written by the legacy `ansible-linuxhost` ClickHouse role. Presence fails the
play unless the operator has reviewed coexistence and sets:

```yaml
clickhouse_legacy_config_acknowledged: true
```

Acknowledgement does not resolve conflicts or transfer ownership. In
particular, legacy `config.d/keeper.xml` runs embedded Keeper inside Server and
is a hard conflict whenever the role manages standalone
`clickhouse-keeper.service`. The preflight fails even when
`clickhouse_legacy_config_acknowledged: true`; migrate or remove the legacy
`keeper.xml` first.

Arbitrary manual fragments cannot be classified semantically; review all
overlapping native paths as a migration prerequisite.

## Check mode and tags

Contract and legacy preflight checks always run. On a fresh host, package
installation is predicted but config parsing and service lifecycle wait for a
normal run because the ClickHouse binaries and units do not yet exist. On an
installed host, templates predict changes and handlers remain suppressed.

Tags: `clickhouse`, `clickhouse_packages`, `clickhouse_config`,
`clickhouse_keeper`, `clickhouse_service`, plus delegated `packages`, `apt`,
`deb`, and service `systemd` tags.

## Non-goals

The role does not manage application databases/tables, firewall rules,
filesystems/LVM, storage sizing, backup/restore, monitoring, replication
policy, or application artifacts other than explicitly declared ClickHouse
executable UDFs. Its narrow system-log retention policy is documented above.
It does not migrate legacy variables or delete legacy/manual configuration.
