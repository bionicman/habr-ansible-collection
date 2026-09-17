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
