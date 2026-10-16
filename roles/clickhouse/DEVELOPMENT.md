# ClickHouse Role Development Notes

## Ownership invariants

- `clickhouse_version` and `clickhouse_server_config` stay explicit required
  inputs; never introduce a release or topology default.
- Package repository mechanics and exact APT installation stay delegated to
  `habr.linuxhost.packages`/`apt_repo`.
- The role owns its three baseline `90-habr-clickhouse*.yaml` fragments, its
  small validation helper, and UDF artifacts/function documents named by
  explicit `clickhouse_executable_udfs` entries. It does not own package main
  configs or foreign fragments and does not garbage-collect removed UDFs.
- System-log policy is a fourth, later `91-habr-clickhouse-system-logs.yaml`
  Server fragment. Keep its defaults private and combine consumer overrides so
  a partial override never replaces unrelated default logs. Its named sections
  are authoritative over the ordinary `90-habr-clickhouse.yaml` fragment;
  absent system-log names remain upstream-owned.
- Empty Keeper config means zero Keeper ownership. Do not add a parallel
  `keeper_enabled` flag.
- Legacy embedded `config.d/keeper.xml` plus non-empty Keeper config is an
  unconditional preflight failure; generic legacy acknowledgement must not
  bypass it.
- The Server package provides the standalone Keeper unit/binary for audited
  version 25.12.5.44; never add the conflicting standalone package without a
  new version-specific package audit.

## Validation and ordering

`extract-from-config` is a preprocessing/parser check, not full semantic
validation. Candidate parsing occurs through the helper because Ansible's
temporary template filename has no `.yaml` suffix. Effective parsing runs after
the atomic template replacement and before `flush_handlers`.

Keeper converges before Server so a consumer can point Server at a local
Keeper. Handler names and isolation are lifecycle contracts. A users fragment
belongs to Server and therefore shares only the Server handler.

ClickHouse 25.12 renames an existing system-log table when its generated CREATE
TABLE statement differs, including a TTL difference. Before a policy change is
restarted on an existing installation, use the declared readiness connection to
first confirm table existence through `system.tables`, then run `ALTER TABLE
... MODIFY TTL` for a desired TTL. Only after confirming a table-level TTL
through `system.tables.create_table_query`, run `ALTER TABLE ... REMOVE TTL`
for a desired no-TTL table. Version
25.12 has no dedicated table-TTL catalog field; the narrow post-ENGINE DDL
clause check is limited to its upstream system-log table definitions. Never use
MATERIALIZE TTL, DROP, or TRUNCATE. The role-owned policy fingerprint prevents
repeat ALTERs on an unchanged run and is committed only after Server effective
config parsing, handler restart, service convergence, and configured started
service readiness. If the required readiness connection is absent, fail before
writing/restarting the changed policy rather than allowing an implicit `_N`
rename.

Package version drift is captured before delegating installation. Queue the
corresponding upgrade restart only after effective config parsing; notifying
both handlers from the package include would let the first Keeper flush start
Server before Server validation.

Executable function documents live beside Server `config.xml`, not in
`config.d`, because the package's `user_defined_executable_functions_config`
glob is relative to that directory. The external function loader observes
`*_function.*ml` changes without a Server restart. Artifact replacement also
refreshes the matching document mtime so `executable_pool` processes are not
left on the previous binary. UDF tasks must never notify the Keeper handler.

## Keeper merge rule

The package main Keeper conffile contains a real example `keeper_server`, not
an inert commented example. The role-owned fragment injects native
`keeper_server.@replace` around the consumer mapping. This is the only schema
augmentation: it prevents hidden package topology while leaving all desired
Keeper fields native and consumer-controlled.
