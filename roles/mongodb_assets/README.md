# MongoDB Assets

Compatibility entry point for managing users on an existing MongoDB server.
It uses the application user tasks from [mongodb](../mongodb/README.md#application-users)
and leaves server packages, configuration, and service state alone.

Existing `mongodb_assets` inputs still apply. Supply the administrative login
and its password. The default endpoint is `127.0.0.1:27017` and the default
authentication database is `admin`. If set, `mongodb_assets_replica_set`
validates the name reported by the configured endpoint.

The role applies changes only on a writable standalone or replica-set
primary. It skips secondary members and arbiters. An empty `mongodb_assets`
list skips PyMongo setup and database access.

If the same playbook also provisions the server, use only the `mongodb` role
and pass it the existing user list.
