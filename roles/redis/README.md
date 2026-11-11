# Redis

Installs Redis on Ubuntu Focal and newer while retaining the configuration
shipped by the selected package version. The role manages a Redis server and an
optional Sentinel discovery endpoint independently, so a host can run either or
both components.

## Configuration model

The role does not edit or replace `/etc/redis/redis.conf`. It starts the
packaged service with `/etc/redis/redis-ansible.conf`, which includes the stock
file first and `/etc/redis/redis.conf.d/*.conf` last. Ansible owns only
`90-ansible.conf` and the small systemd drop-in selecting the wrapper.

This makes package defaults transitive across Redis versions: upgrades replace
or merge their own stock conffile as usual, while explicit role overrides keep
winning because they are read last.

For Sentinel-managed replication, set `redis_server_runtime_config_enabled:
true` and omit `replicaof`/`slaveof` from `redis_server_config`. The service
then starts with `/var/lib/redis/ansible/redis.conf`, which includes the static
wrapper. Redis owns this file and its mode-0700 parent directory, so
`CONFIG REWRITE` can persist runtime topology without changing Ansible policy.
The role seeds the runtime file only when absent. After a one-time `REPLICAOF`
bootstrap, issue `CONFIG REWRITE` on each new replica and verify its result;
Sentinel also requests a rewrite when it changes replication topology. This
mode is opt-in, and existing standalone and staging configurations retain the
original root-owned wrapper. Do not use a static `replicaof` in an included
configuration with this mode: it can override the topology on restart.

Redis may append other non-default effective settings, including credentials,
to its runtime file when rewriting it. Keep the runtime directory private to
the `redis` user, exclude it from public backups and logs, and inspect its
permissions after package upgrades. Ansible does not template over an existing
runtime file. Redis 8.2.8 was observed creating rewritten files with mode 0644
under a normal process umask. The service drop-ins set `UMask=0077` and the
private directory remains mode 0700. Rewritten values may shadow later changes
in the included static policy; the role fails if that policy changes while
runtime state already exists, requiring a controlled migration before restart.

`redis_server_config` is a mapping from an exact Redis directive to a value.
Booleans render as `yes`/`no`, `null` renders a valueless directive, and a list
renders the directive once per item. Other values are emitted verbatim; quote
values in YAML when Redis syntax requires quoting.

For `save`, an explicit empty list renders `save ""`, disabling the stock
snapshot schedule. Omitting `save` leaves the package's schedule in effect;
a nonempty list renders one `save` directive per schedule.

Configuration task output is hidden by default because this mapping may contain
passwords. Secrets should still be stored in Ansible Vault.

## Repositories

`redis_repository` accepts:

- `ubuntu` (default): use the distribution archive without adding a source;
- `official`: add the current official `packages.redis.io` repository through
  `habr.linuxhost.apt_repo`; it supports Ubuntu Jammy, Noble and Resolute;
- `ppa_redislabs`: add the historical Redis Labs PPA through
  `habr.linuxhost.apt_repo`; it currently publishes for Focal, Jammy and Noble;
- `unmanaged`: use a repository configured outside this role.

The PPA itself recommends the newer official Redis APT repository and currently
stops at Redis 7.4. It remains available for the Focal-era compatibility
contract, but is not the default.

## Variables

```yaml
redis_repository: ubuntu
redis_repository_manage: true
redis_package_version: ""

redis_server_packages:
  - redis-server
redis_server_enabled: true
redis_server_package_state: present
redis_server_service_enabled: true
redis_server_service_state: started

redis_server_config_manage: true
redis_server_config_no_log: true
redis_server_config: {}
redis_server_runtime_config_enabled: false

redis_sysctl: {}

redis_sentinel_enabled: false
redis_sentinel_bind: 127.0.0.1 -::1
redis_sentinel_port: 26379
redis_sentinel_protected_mode: true
redis_sentinel_requirepass: ""
redis_sentinel_announce_ip: ""
redis_sentinel_announce_port: 0
redis_sentinel_monitors: []
redis_sentinel_reseed: false
```

`redis_package_version` accepts the complete Debian version reported by
`apt policy`. When non-empty, that exact version is requested for every enabled
server and Sentinel package and APT downgrades are allowed so the declared
version remains convergent. Package names must not already contain `=version`.

For example, Redis 8.2.8 from the official repository on Ubuntu Noble is:

```yaml
redis_repository: official
redis_package_version: "6:8.2.8-1rl1~noble1"
redis_server_packages:
  - redis-server
```

The complete Debian version is distribution-specific. Obtain it from the
configured repository instead of constructing it from the upstream version.

Example overrides:

```yaml
redis_server_config:
  bind: 127.0.0.1 10.0.0.10
  protected-mode: true
  maxmemory: 512mb
  maxmemory-policy: allkeys-lru
  save:
    - 900 1
    - 300 10
```

`redis_sysctl` is an optional mapping for Redis-specific kernel requirements,
for example `vm.overcommit_memory: "1"` on hosts that use background saves.

## Tags

- `redis_repository`
- `redis_packages`
- `redis_config`
- `redis_sentinel`

## Sentinel discovery

The stock Ubuntu `sentinel.conf` contains an active example monitor, while a
running Sentinel rewrites its configuration with IDs, epochs and observed
topology. The role therefore never uses that stock example and never templates a
complete file on every run. It seeds `/etc/redis/sentinel-ansible.conf` only
when absent, gives it to the `redis` user, and starts the packaged service with
that writable state file through a systemd drop-in.
Set `redis_sentinel_config_file` to a file under
`redis_server_runtime_config_dir` for a private state directory on new
installations. The role creates that directory with mode 0700. Existing users
retain the historical path unless they explicitly change it. Rewritten
Sentinel state can contain both Sentinel and Redis credentials.

Every declared monitor is checked after startup with
`SENTINEL GET-MASTER-ADDR-BY-NAME`, then `ROLE` on the reported endpoint. The
reported master may differ from the seed after failover; the check requires a
valid address and port, a reachable server, and an authenticated `master` role.
Raw command output remains hidden by default, while failures report whether
authentication, discovery, or role verification failed. This is a per-Sentinel
check; consumers with several Sentinels must separately confirm that they
agree on one master. Both the Sentinel client password and each monitor's
`auth_pass` should come from a secret store.
Bootstrap syntax validation starts a temporary Sentinel using loopback monitor
addresses and no announce settings, so it does not join the configured HA group.

```yaml
redis_server_enabled: false
redis_sentinel_enabled: true
redis_sentinel_bind: "0.0.0.0 ::"
redis_sentinel_requirepass: "{{ vault_redis_sentinel_requirepass }}"
redis_sentinel_monitors:
  - name: amassica-staging
    host: 10.114.0.2
    port: 6379
    quorum: 1
    auth_pass: "{{ vault_redis_requirepass }}"
    down_after_milliseconds: 5000
    failover_timeout: 60000
```

Monitor variables are bootstrap inputs rather than a whole-file desired state.
Changing them after the seed exists does not update Sentinel's runtime state.
API-based monitor reconciliation and credential rotation are separate future
capabilities.

Setting `redis_sentinel_reseed: true` explicitly stops Sentinel and removes its
writable state before recreating it from the bootstrap variables. This is a
destructive recovery/rotation operation and must not be stored as a persistent
host default.

## Upstream documentation

- https://redis.io/docs/latest/operate/oss_and_stack/install/install-stack/apt/
- https://github.com/redis/redis-debian
