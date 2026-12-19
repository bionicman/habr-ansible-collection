# MongoDB

Installs and configures MongoDB Community Server from the official MongoDB APT
repository on Ubuntu. The role manages one `mongod` service and can explicitly
take ownership of a declarative YAML configuration, keyfile authorization, and
bootstrap of a single-member replica set.

## Compatibility

The role distinguishes MongoDB's published platform support from APT repository
availability. `mongodb_platform_policy: upstream` is the default and accepts
only combinations in the upstream support matrix. `repository` additionally
accepts suites for which MongoDB publishes signed packages but has not yet
listed the OS in its platform matrix.

MongoDB 8.2 and 8.3 repositories use the MongoDB 8.0 signing key. MongoDB 9.0
uses `server-9.asc`.

| MongoDB | Focal | Jammy | Noble | Resolute |
|---------|-------|-------|-------|----------|
| 7.0 | upstream | upstream | - | - |
| 8.0 | upstream | upstream | upstream | - |
| 8.2 | upstream | upstream | upstream | - |
| 8.3 | upstream | upstream | upstream | explicit Noble fallback |
| 9.0 | - | upstream | upstream | upstream |

MongoDB 6.0 and older are excluded because they are end-of-life. MongoDB 9.0
can use the native Resolute repository. The 8.3 Resolute index contains tools
but no server packages, so the role requires an explicit Noble fallback for
that series.

MongoDB 8.0 and newer have an RSEQ incompatibility with TCMalloc per-CPU caches
on Linux 6.19 through 7.0.13. The role fails before repository or package
changes unless the explicit lower-performance fallback is enabled for
MongoDB 8.2 or newer.

Upstream references:

- https://www.mongodb.com/docs/community-platform-support/
- https://www.mongodb.com/docs/manual/administration/production-notes/
- https://www.mongodb.com/docs/manual/tutorial/install-mongodb-on-ubuntu/

## Basic Server

```yaml
mongodb_version: "8.0"
mongodb_packages:
  - mongodb-org

mongodb_service_enabled: true
mongodb_service_state: started

mongodb_config_manage: true
mongodb_storage_db_path: /var/lib/mongodb
mongodb_system_log_path: /var/log/mongodb/mongod.log
mongodb_net_port: 27017
mongodb_net_bind_ip: 127.0.0.1
```

`mongodb_config_manage` defaults to `false`. Package installation and service
lifecycle therefore leave the package-owned `/etc/mongod.conf` untouched until
the operator explicitly transfers configuration ownership to the role.
Replica-set and authorization settings require managed configuration and fail
validation otherwise.

`mongodb_config_overrides` recursively overlays the role baseline before
role-owned replication and security fields are added:

```yaml
mongodb_config_overrides:
  storage:
    wiredTiger:
      engineConfig:
        cacheSizeGB: 1
  setParameter:
    diagnosticDataCollectionEnabled: false
```

## Resolute

Set `mongodb_version: "9.0"` for a native Resolute install. The default upstream
policy uses the host's suite. For Ubuntu kernels reported as `7.0.0-*`, the
role reads the upstream version in `/proc/version_signature` when available.

To use Noble MongoDB 8.3 packages on Resolute, set the repository and platform
policy explicitly. The workaround below is required on affected kernels:

```yaml
mongodb_version: "8.3"
mongodb_platform_policy: repository
mongodb_repository_suite: noble
mongodb_tcmalloc_rseq_workaround: true
```

The role delegates a systemd drop-in with `GLIBC_TUNABLES=glibc.pthread.rseq=1`,
which makes TCMalloc use per-thread caches. On fixed Ubuntu 7.0 kernels,
MongoDB 8.0.37, 8.3.16, and 9.0.4 are the first releases in their series that
recognize Ubuntu's upstream kernel signature. The role checks the installed
version before removing its workaround on such a kernel.

`null` leaves the drop-in unmanaged, `true` ensures it is present, and `false`
explicitly removes this role's drop-in.

## Replica Set And Authorization

The initial topology contract bootstraps exactly one member. Use a DNS hostname
for its replica-set identity; MongoDB 5.0 and newer reject IP-only member
configurations in common split-horizon cases.

```yaml
mongodb_replica_set_name: amassica-staging
mongodb_replica_set_initiate: true
mongodb_replica_set_member: localhost:27017

mongodb_config_manage: true
mongodb_security_authorization: true
mongodb_security_keyfile_state: present
mongodb_security_keyfile_content: "{{ vault_mongodb_keyfile }}"
mongodb_admin_user: ansible-admin
mongodb_admin_password: "{{ vault_mongodb_admin_password }}"
mongodb_admin_roles:
  - role: root
    db: admin
```

On a new deployment, the role starts `mongod` with keyfile access control,
initiates the replica set through MongoDB's localhost exception, waits for a
primary, and creates the first administrator. Subsequent runs authenticate and
verify health without recreating or rotating the administrator.

The keyfile must contain 6-1024 base64 characters. It is written as
`mongodb:mongodb` with mode `0400`. Store both keyfile and password values in
Ansible Vault. `mongodb_security_keyfile_state` defaults to `unmanaged`; use
`absent` only for deliberate cleanup of the configured keyfile path.

## Check Mode

On an unprepared host, check mode validates the platform and reports package
changes without assuming that the package-created `mongodb` account or binaries
already exist. Replica-set initiation and first-user creation run only in normal
mode. On a prepared host, configuration and service state are checked normally.

## Tags

- `mongodb`
- `mongodb_repository`
- `mongodb_packages`
- `mongodb_config`
- `mongodb_security`
- `mongodb_replica_set`

## Migration From The Legacy Role

- `mongodb_server` is removed; this role always provisions a server.
- `mongodb_tools` and the unconditional shell/tools installation are removed;
  select packages through `mongodb_packages`.
- `mongodb_conf_*` variables map to the shorter server/config variables above.
- `mongodb_conf_replication_repl_set_name` becomes
  `mongodb_replica_set_name`.
- The unversioned exporter binary from Habr storage is intentionally not
  migrated. Exporter lifecycle belongs in a separately versioned role.

## Non-goals

- Multi-member replica-set orchestration or reconfiguration.
- Sharding.
- Application database/user lifecycle beyond the first administrator.
- Exporter installation.
- In-place major-version upgrades.
