# MongoDB

Installs and configures MongoDB Community Server from the official MongoDB APT
repository on Ubuntu. The role manages one `mongod` service and can explicitly
take ownership of a declarative YAML configuration, keyfile authorization, and
bootstrap of a single-member replica set. It can also manage application users
and their database-scoped privileges.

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
has a native Resolute repository. The 8.3 Resolute repository publishes tools
but no server packages. The documented 8.3 fallback uses Noble packages.

MongoDB 8.x must not use TCMalloc per-CPU caches on Linux kernels from 6.19
through 7.0.13 due to an upstream RSEQ incompatibility. The role fails before
repository or package changes unless the explicit lower-performance fallback
is enabled for MongoDB 8.2 or newer. For MongoDB 9.0 the server handles kernel
compatibility at startup.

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

Set `mongodb_version: "9.0"` for a native Resolute installation. MongoDB
supports Resolute starting with 9.0.4.

MongoDB 8.3.8 Noble packages have been exercised on Resolute amd64 outside
MongoDB's platform matrix. The affected Resolute
kernel also requires keeping glibc's RSEQ registration enabled, which makes
TCMalloc fall back from per-CPU to per-thread caches and can reduce performance.

Enabling both deliberate compatibility boundaries requires:

```yaml
mongodb_version: "8.3"
mongodb_platform_policy: repository
mongodb_repository_suite: noble
mongodb_tcmalloc_rseq_workaround: true
```

The role delegates a systemd drop-in with
`GLIBC_TUNABLES=glibc.pthread.rseq=1`. Remove the workaround after booting a
kernel with the complete RSEQ fix and after MongoDB supports the distro's
kernel version mapping. Cross-release suite substitution is never a default.
The variable is tri-state: `null` leaves the drop-in unmanaged, `true` ensures
it is present, and `false` explicitly removes this role's drop-in.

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
mongodb_admin_bootstrap: true
mongodb_admin_user: ansible-admin
mongodb_admin_password: "{{ vault_mongodb_admin_password }}"
mongodb_admin_roles:
  - role: root
    db: admin
```

`mongodb_replica_set_initiate: true` explicitly requests one-member replica
initialization. `mongodb_admin_bootstrap: true` explicitly requests creation
of the first administrator. Both default to `false`. With both enabled,
the role starts `mongod` with keyfile access control, initializes the replica
set, waits for its primary, and creates the first administrator through the
localhost exception. Repeating bootstrap verifies an existing administrator
without rotating its password.

Keep `mongodb_security_authorization: true` after provisioning. Clear the
two bootstrap requests once the initial setup is complete. For an
existing standalone server, request first-administrator bootstrap without
setting the replica-set inputs.

The keyfile must contain 6-1024 base64 characters. It is written as
`mongodb:mongodb` with mode `0400`. Store both keyfile and password values in
Ansible Vault. `mongodb_security_keyfile_state` defaults to `unmanaged`; use
`absent` only for deliberate cleanup of the configured keyfile path.

## Application Users

Set `mongodb_assets` to the desired application accounts. The default empty
list leaves application users unchanged. The role connects directly to the
configured endpoint. It applies the user list on a writable standalone or
replica-set primary and skips secondary members and arbiters. The same
inventory can target every member of a replica set. The play reports which
endpoints skipped user management, including when a member reports no
primary. Rerun after an election if user management did not complete.

The user management inputs default to the server role's corresponding
settings:

| Application user input | Default source |
|------------------------|----------------|
| `mongodb_assets_login_host` | `mongodb_bootstrap_host` |
| `mongodb_assets_login_port` | `mongodb_net_port` |
| `mongodb_assets_login_database` | `mongodb_admin_database` |
| `mongodb_assets_login_user` | `mongodb_admin_user` |
| `mongodb_assets_login_password` | `mongodb_admin_password` |
| `mongodb_assets_replica_set` | `mongodb_replica_set_name` |

`mongodb_assets_replica_set` checks the endpoint's replica-set name.
Bootstrap and application user management require PyMongo 3.11 or newer in
Ansible's target Python. `mongodb_assets_python_packages` defaults to
`[python3-pymongo]`, including on Ubuntu 22.04 and 24.04 with PyMongo 3.11.
The role accepts those packages and uses strict module compatibility checks
with PyMongo 4 and newer. Set the package list to empty if the target
interpreter already has a compatible PyMongo installation.
Server-only operation without bootstrap or application users skips the Python
driver setup.

## Contract

Each database entry accepts only:

- `database`: Required non-empty application and authentication database name.
- `state`: Required and currently limited to `present`.
- `users`: Required list, which may be empty.

The database entry declares a namespace but does not independently create or
drop it. Removing an entry does not remove undeclared users or data.

Each user entry accepts:

- `name`: Required non-empty user name.
- `state`: `present` or `absent`.
- `password`: Required and non-empty for `present`; forbidden for `absent`.
- `roles`: Required non-empty list for `present`; each role must be an explicit
  `{role, db}` mapping.
- `update_password`: `on_create` by default; `always` is an explicit rotation
  request.
- `authentication_restrictions`: Optional list of mappings containing
  `clientSource` and/or `serverAddress` string lists.

Omitting `authentication_restrictions` means the desired restriction list is
empty. Consequently, a later role or restriction change also removes
previously configured restrictions. Use an explicit list whenever restrictions
must remain present.

MongoDB identifies accounts as `name@database`; network origin is not part of
the account identity. The role grants no implicit privileges. In particular,
it does not default to `readWrite` or any administrative role.

## Example

```yaml
mongodb_assets_login_host: 127.0.0.1
mongodb_assets_login_database: admin
mongodb_assets_login_user: automation-admin
mongodb_assets_login_password: "{{ vault_mongodb_admin_password }}"
mongodb_assets_replica_set: application-rs

mongodb_assets:
  - database: application
    state: present
    users:
      - name: application
        state: present
        password: "{{ vault_application_mongodb_password }}"
        roles:
          - role: readWrite
            db: application
        authentication_restrictions:
          - clientSource:
              - 127.0.0.1
              - ::1
```

The corresponding URI is conceptually:

```text
mongodb://application:<password>@127.0.0.1:27017/application?authSource=application&replicaSet=application-rs
```

Cross-database roles remain explicit:

```yaml
mongodb_assets:
  - database: reporting
    state: present
    users:
      - name: reporting-worker
        state: present
        password: "{{ vault_reporting_mongodb_password }}"
        roles:
          - role: readWrite
            db: reporting
          - role: read
            db: application
```

## Password Rotation

MongoDB cannot compare a supplied plaintext password with the stored
credential. `update_password: on_create` therefore preserves idempotency and
does not rotate an existing password. For a controlled rotation, update the
secret, temporarily set `update_password: always`, apply once, then restore
`on_create`. Leaving `always` enabled reports a change on every run.

## User Removal

Removing a user does not drop its database, collections, or data:

```yaml
mongodb_assets:
  - database: application
    state: present
    users:
      - name: retired-worker
        state: absent
```

## Check Mode

On an unprepared host, check mode validates the platform and reports package
changes without assuming that the package-created `mongodb` account or binaries
already exist. Replica-set initiation and first-user creation run only in normal
mode. On a prepared host, configuration and service state are checked normally.
Application user checks query the running endpoint when PyMongo is already
installed. On a fresh host, check mode can report the package changes before
it can inspect database users.

## Tags

- `mongodb`
- `mongodb_repository`
- `mongodb_packages`
- `mongodb_config`
- `mongodb_security` applies MongoDB configuration and keyfile settings.
- `mongodb_bootstrap` and `mongodb_replica_set` run the requested bootstrap
  against an already-running server.
- `mongodb_assets`
- `mongodb_assets_packages`
- `mongodb_assets_users`

## Migration From The Legacy Role

- `mongodb_server` is removed; this role always provisions a server.
- `mongodb_tools` and the unconditional shell/tools installation are removed;
  select packages through `mongodb_packages`.
- `mongodb_conf_*` variables map to the shorter server/config variables above.
- `mongodb_conf_replication_repl_set_name` becomes
  `mongodb_replica_set_name`.
- The unversioned exporter binary from Habr storage is intentionally not
  migrated. Exporter lifecycle belongs in a separately versioned role.

## Upgrading from `mongodb_assets`

Move the existing `mongodb_assets` list into the server role's inputs and
remove the second role invocation. The compatibility role remains available
for playbooks that manage users on an existing MongoDB server. Both entry
points now require a writable endpoint for user management. Target all replica
members, or a separately managed endpoint that tracks the primary.

Existing provisioning playbooks that relied on `mongodb_security_authorization`
to create the first administrator must add `mongodb_admin_bootstrap: true`
to their initial provisioning run.

The server role removes the former `/usr/local/libexec/habr-mongodb` bootstrap
script directory. Bootstrap no longer requires `mongosh`.

## Non-goals

- Multi-member replica-set orchestration or reconfiguration.
- Sharding.
- Application database contents, collections, and indexes.
- Exporter installation.
- In-place major-version upgrades.
