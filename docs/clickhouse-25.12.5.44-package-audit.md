# ClickHouse 25.12.5.44 Debian package audit

Audit target: official ClickHouse `stable` APT repository, Ubuntu 24.04 amd64,
upstream version `25.12.5`, Debian version/revision `25.12.5.44`. The package
index and downloaded artifacts were inspected on 2026-09-15. Artifact SHA-256
values matched the official `Packages.gz` index.

## Package metadata

| Package | Exact version | Size | Dependency / relationship | SHA-256 |
| --- | --- | ---: | --- | --- |
| `clickhouse-common-static` | `25.12.5.44` | 215,643,494 | Provides `clickhouse-common`, `clickhouse-server-base`; replaces both; suggests debug symbols | `29debd67102d57ebf9b01d0535b9bdff1d656b19f879fe902837f68dc86e1118` |
| `clickhouse-server` | `25.12.5.44` | 214,170 | Depends exactly on common-static; provides `clickhouse-keeper`, `clickhouse-server-common`; replaces server-common/server-base; recommends `libcap2-bin` | `68526337d9671883cafeeb2797d8bd8dabdc8d73805c3d9a7d71e3d021767b46` |
| `clickhouse-client` | `25.12.5.44` | 184,832 | Depends exactly on common-static; replaces/conflicts `clickhouse-compressor` | `92536a38dc5ca5dce958a4c1b866595ecf63589f46435177773848590fffa7ae` |
| `clickhouse-keeper` | `25.12.5.44` | 151,639,228 | Standalone static alternative; conflicts with `clickhouse-server`; suggests Keeper debug symbols | `f7a4fa13dc874217e871af352dd2a71082ee630bcd3e3e470753689d8b5d7b8a` |

The Server deployment package set is common-static + server + client. The
separate Keeper package cannot be co-installed and is not required: Server
contains the Keeper symlinks, config, and unit.

## Files and package ownership

- `clickhouse-common-static` owns the 762,491,272-byte ELF
  `/usr/bin/clickhouse` and `/usr/bin/clickhouse-extract-from-config` symlink,
  plus shared resources such as `/usr/share/clickhouse/protos`.
- `clickhouse-server` owns `/usr/bin/clickhouse-server`,
  `/usr/bin/clickhouse-keeper`, `/usr/bin/clickhouse-keeper-client`, and
  `/usr/bin/clickhouse-keeper-converter` symlinks to `clickhouse`.
- Server conffiles are `/etc/clickhouse-server/config.xml`,
  `/etc/clickhouse-server/users.xml`, and
  `/etc/clickhouse-keeper/keeper_config.xml`.
- Server installs `/lib/systemd/system/clickhouse-server.service` and
  `/lib/systemd/system/clickhouse-keeper.service`. Both run as
  `clickhouse:clickhouse`; the former starts
  `/usr/bin/clickhouse-server --config=/etc/clickhouse-server/config.xml`, and
  the latter starts
  `/usr/bin/clickhouse-keeper --config=/etc/clickhouse-keeper/keeper_config.xml`.
- `clickhouse-client` owns `/etc/clickhouse-client/config.xml` and client/tool
  symlinks including `/usr/bin/clickhouse-client`, `clickhouse-local`,
  `clickhouse-benchmark`, `clickhouse-format`, and `clickhouse-compressor`.
- The conflicting standalone Keeper package owns a 521,198,184-byte
  `/usr/bin/clickhouse-keeper`, Keeper client/converter symlinks, the same main
  Keeper conffile, and the same Keeper systemd unit.

The package main Server config uses `/var/lib/clickhouse/` for data,
`/var/lib/clickhouse/user_files/`, `/var/lib/clickhouse/access/`,
`/var/lib/clickhouse/format_schemas/`, and logs under
`/var/log/clickhouse-server`. The packaged Keeper example uses
`/var/lib/clickhouse/coordination/{logs,snapshots}` and
`/var/log/clickhouse-keeper`.

## Maintainer scripts

The Server `postinst configure` invokes `clickhouse install`. Exact-tag source
and artifact script inspection show that it:

- creates system `clickhouse` group and user when absent; the user has
  `/nonexistent` home and `/bin/false` shell;
- creates/preserves Server main configs plus `config.d`/`users.d`, creates
  data, log, and pid directories, sets data to `0700`, log to `0770`, pid to
  owner rwx/group+other read, and applies `clickhouse` ownership;
- writes `/etc/security/limits.d/clickhouse.conf` with soft/hard `nofile`
  1,048,576;
- creates/repairs ClickHouse tool symlinks and optionally applies binary
  capabilities when `setcap` is available;
- preserves existing main `config.xml`/`users.xml` and derives existing data
  and log paths from them;
- prepares Keeper config/data/log ownership and modes;
- runs `systemctl daemon-reload` and enables `clickhouse-server.service` on a
  systemd host (or configures SysV fallback).

It contains no `systemctl start`, `restart`, or Keeper enable operation. Thus
APT may alter files, ownership, capabilities, daemon state, and Server enable
state, but this revision's maintainer script does not itself start/restart
Server or enable/start Keeper. Live reinstall/upgrade must still re-check these
observations because conffile resolution and package-manager behavior are
environmental.

The standalone Keeper `postinst` creates the same system user/group if absent,
creates Keeper data/log directories as `0700`/`0770`, owns/chmods its config
directory, runs daemon-reload, and enables Keeper. It does not start/restart it.

## Configuration and validation facts

Server supports XML/YAML fragments in `config.d`; users/profiles/quotas use
`users.d`; Keeper supports `keeper_config.d`. Files are merged in lexical
order. The package main Keeper conffile contains an active example singleton
topology, which is why the role uses native `@replace` for the explicitly
declared `keeper_server` subtree.

`clickhouse extract-from-config` for this exact tag invokes `ConfigProcessor`,
supports `--config-file`, `--key`, `--try`, and `--users`, and returns nonzero
on preprocessing/parser errors. It does not instantiate runtime Server/Keeper
settings, bind ports, load metadata, or verify Keeper quorum, so it is only a
syntax/merge/include validation mechanism.

## Executable UDF follow-up facts

With the package data path, the default `user_scripts_path` resolves to
`/var/lib/clickhouse/user_scripts/`. The packaged config loads executable UDF
definitions matching `*_function.*ml`; a definition uses native `function`
fields such as type (`executable`/`executable_pool`), name, command, format,
arguments, and return type. The executable must be runnable by the
`clickhouse` service user; a safe deployment would use `clickhouse:clickhouse`
or root ownership with group/other read+execute and no write access for the
service.

The executable-function loader supports config reload, so a restart is not an
intrinsic ClickHouse requirement, but deployment must validate actual
function discovery/execution. SigNoz publishes `histogram-quantile/v0.0.1` and
places its `histogramQuantile` binary in this user-scripts path. Artifact
download, checksum/version policy, and the SigNoz-specific function definition
belong in the future SigNoz consumer role unless a second generic use case
justifies a narrow ClickHouse artifact capability.
