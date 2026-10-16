# SigNoz role development notes

## Ownership invariants

- Core and SigNoz Collector are one explicitly pinned deployment tuple, but
  their artifacts, configs, units, and restart signals remain isolated.
- The role owns only its service account, configured roots, narrow config/state
  paths, two units, and invocation of upstream migration commands.
- PostgreSQL, ClickHouse, Keeper, executable UDFs, external OTel gateways,
  firewall, proxy/TLS, topology, and secret lookup remain external.
- Installation-root parents are inspected, never mutated. Every runtime path
  in units and Core environment derives from the configured roots.

## Release invariants

- Never extract into a final release directory or `current`.
- A release becomes managed only after its expected archive tree validates and
  `.ansible-release` records component, exact version, and exact checksum.
- Publish by a same-filesystem atomic move, then converge the symlink.
- Never silently accept another marker version/checksum, delete old releases,
  or implement transitions in this first role version.
- Keep archive mechanics local to this role; do not introduce a generic
  release-deployment framework without a separate cross-role requirement.

## Lifecycle invariants

- Keep migration ordering visible in `tasks/lifecycle.yml`.
- Keep the configurable apply timeout scoped to `migrate sync up` and
  `migrate async up`; do not put it in the shared Collector environment or
  apply it to readiness, bootstrap, or sync-check commands.
- Migration state belongs to SigNoz in ClickHouse, never to an Ansible marker.
- Run Core and require `/api/v1/health` success before `migrate sync check` and
  ingester startup. Do not gate on `migrate async check`.
- Do not model migrations as a persistent systemd unit.
- Unit materialization stays local because the shared `systemd_unit` primitive
  couples changed units to immediate lifecycle actions; this role must combine
  artifact/config/unit changes and delay lifecycle until after migrations.
- Preserve independent Core and Collector restart decisions.

## Secrets and tests

- Keep all secret-bearing rendering and migration invocation under `no_log`.
- Do not add environment lookups or secret generation.
- Contract/render/archive tests are local evidence only. Live service,
  database, and readiness behavior requires the documented LXD integration
  plan.
