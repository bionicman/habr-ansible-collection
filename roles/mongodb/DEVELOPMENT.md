# MongoDB role development notes

The old `ansible-linuxhost` role is provenance, not an implementation template.
Do not restore `apt_key`, unconditional client/tool installation, or the
unversioned exporter download.

## Invariants

- Validate distro/version/architecture/kernel before repository changes.
- Keep upstream certification separate from signed repository availability.
- Do not infer server availability from an APT Release file; inspect package
  indexes for mongodb-org-server on every added suite and architecture.
- Render operator overrides first; apply role-owned replication and security
  fields last.
- Keep configuration ownership explicit. Default execution must not rewrite
  package configuration, remove a keyfile, or remove a systemd drop-in.
- Delegate systemd drop-in materialization and lifecycle to `systemd_unit`;
  MongoDB owns only the decision to request its compatibility drop-in.
- Never place administrator passwords or keyfile contents in command arguments
  or normal Ansible output.
- Bootstrap only one replica-set member. A future multi-member reconciler must
  be a separate topology concern rather than an expanded loop here.

## Authorization bootstrap

Only `mongodb_replica_set_initiate` and `mongodb_admin_bootstrap` enable the
bootstrap phase. The server role can configure authorization independently.
The bootstrap tag prepares its own Python dependency and checks for a running
listener. The security tag configures authorization and keyfile settings.

MongoDB's localhost exception permits `replSetInitiate`, status inspection, and
creation of the first user while access control is enabled and no users exist.
The order is therefore fixed:

1. Deploy keyfile and final authorization/replication configuration.
2. Start or restart `mongod`.
3. Initiate the one-member replica set when it is uninitialized.
4. Wait for PRIMARY.
5. Create the first administrator.
6. Verify an authenticated ping.

If authentication fails on a deployment that already has users, first-user
creation also fails closed. Do not add password rotation semantics without an
explicit contract and tests for existing authenticated deployments.

## Application user management

Both entry points use the same validated database-to-user list and the same
PyMongo dependency setup. The compatibility role enters only the application
user tasks.

PyMongo 3.11 added direct connections and is the role's minimum. The role
relaxes the upstream user module's version check for PyMongo 3.x after
checking its own minimum. Test the Ubuntu 22.04 and 24.04 packages when
changing how user tasks connect or reconcile users.

Probe the configured endpoint with a direct `hello` before reconciling users.
Use a direct connection for `mongodb_user` as well. If the member steps down
between the probe and the write, MongoDB rejects the write and the run can be
retried. Reject a mismatched replica-set name before user management.
Make skipped reconciliation visible, including when the endpoint reports no
primary. Keep the probe readable in check mode and redact tasks that handle credentials.

Only the bootstrap path needs raw MongoDB commands for authenticated
initialization and the first-user localhost exception. Application user
changes use `community.mongodb.mongodb_user`.
