# ClickHouse Ubuntu 24.04 integration plan

Role-local tests deliberately cover only contracts, rendering, ownership, and
lifecycle structure. Run the following destructive-to-container scenarios in
disposable Ubuntu 24.04 amd64 LXD containers; do not infer host convergence
from localhost/macOS tests.

## Clean-host scenario

1. Start a clean systemd-enabled Ubuntu 24.04 amd64 container and record its
   initial package/config/service state.
2. Apply the role with exact version `25.12.5.44`, explicit loopback Server
   config, explicit single-node Keeper config, and explicit readiness mappings.
3. Verify the official deb822 source/key, installed package set, and exact
   `dpkg-query` versions. Confirm no standalone `clickhouse-keeper` package is
   installed.
4. Verify `/usr/bin/clickhouse`, Server/client/Keeper symlinks and reported
   versions; `clickhouse:clickhouse`; config/data/log directories and modes;
   both package units; and enabled/running state.
5. Run `clickhouse extract-from-config` against Server, users, and Keeper
   configs. Start Keeper, require `ruok -> imok`, start Server, run `SELECT 1`,
   and query `system.zookeeper` to establish Server-to-Keeper connectivity.
6. Run the identical play again. Require `changed=0` and unchanged unit
   invocation IDs/start timestamps.
7. Change only valid Server config. Require only Server restart and successful
   readiness. Change only users config and require only Server restart.
8. Change only valid Keeper config. Require only Keeper restart; Server must
   retain its invocation ID.
9. Exercise the installed candidate validator with malformed Server and Keeper
   YAML and require nonzero results. (The public mapping inputs themselves are
   deterministically serialized as valid YAML.) Then run the role with
   syntactically valid but invalid merged/effective Server and Keeper mappings;
   require play failure before handler flush and document the installed failed
   fragment for rollback/inspection.
10. Reinstall `25.12.5.44`, then upgrade to another explicitly audited exact
    revision. Observe conffile prompts/noninteractive resolution, ownership and
    mode changes, `clickhouse install` output, daemon reload/enable activity,
    and whether any unit invocation ID changes during APT itself. Re-run the
    role and require exact-version and readiness convergence.

## Package audit checks in the container

Use `apt-cache show/policy/depends`, `dpkg-deb -I/-c`, `dpkg-query -L`,
`dpkg-statoverride`, `getent passwd/group`, `systemctl cat/is-enabled/show`, and
filesystem `stat`. Compare results with `roles/clickhouse/README.md`; update
version-specific claims only from captured official artifact evidence.

## Legacy-host migration scenario

1. Build a disposable Ubuntu host using representative legacy
   `ansible-linuxhost` artifacts: its package set and filenames in Server
   `config.d`/`users.d`, including embedded `keeper.xml` where applicable.
2. First run the new role without acknowledgement. Require preflight failure
   before repository/package/config mutation.
3. Review native-path overlaps. Remove or migrate conflicting legacy fragments
   explicitly outside this role; never have the new role delete them. Embedded
   Keeper must be stopped/migrated before enabling standalone Keeper on the
   same endpoint.
4. Re-run with `clickhouse_legacy_config_acknowledged: true`. Verify all
   remaining legacy/manual files and checksums are preserved, new role-owned
   filenames appear separately, no directory is cleaned, package installation
   remains valid, and ClickHouse starts.
5. Exercise one deliberate logical conflict. Confirm it is either rejected by
   effective parsing/startup or recorded as a manual preflight item; do not
   accept silent destructive resolution.
6. Run again and require no changes/no restarts. Document the explicit rollback
   (remove only new role-owned fragments and restore prior lifecycle), without
   teaching the role to translate legacy variables automatically.
