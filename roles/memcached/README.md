# Memcached

Installs the Ubuntu Memcached package and manages one or more isolated
instances through a systemd template unit. Each instance has its own config,
TCP port or Unix socket, memory limit and connection limit.

The role is intended for compact shared application hosts. It does not manage
application cache keys, persistence, replication, exporters or network
firewalls.

## Variables

- `memcached_package_name`: package to install (default: `memcached`).
- `memcached_wrapper_path`: package-provided systemd wrapper executable.
- `memcached_default_service_manage`: manage the packaged singleton service
  when named instances are declared (default: `true`).
- `memcached_instances`: declarative list of named instances.

Instance fields:

- `name`: required systemd-safe identifier;
- `state`: `present` or `absent` (default: `present`);
- `enabled`: enable the instance at boot (default: `true`);
- `service_state`: `started` or `stopped` (default: `started`);
- `user`: runtime user (default: `memcache`);
- `memory_mb`: cache memory limit in MiB (default: `64`);
- `max_connections`: simultaneous connection limit (default: `1024`);
- `listen`: addresses passed as one comma-separated listener value (default:
  `['127.0.0.1']`);
- `port`: TCP port (default: `11211`);
- `socket`: optional Unix socket path;
- `socket_mode`: optional Unix socket mode accepted by Memcached;
- `extra_options`: additional complete command-line options, one per item.

## Example

```yaml
memcached_instances:
  - name: application_prod
    memory_mb: 256
    max_connections: 1024
    listen:
      - 127.0.0.1
    port: 11211

  - name: application_stage
    memory_mb: 64
    port: 11212
```

When at least one named instance is declared, the role disables and stops the
packaged singleton `memcached.service` to prevent an accidental listener on its
default port. Removing an instance stops and disables its unit before deleting
its configuration.

In check mode the role reports package and file changes without mutating
systemd state, so a first run remains useful before Memcached is installed.

A shared unit-template change restarts all running managed instances. A change
to one instance configuration restarts only that instance. If both change in
the same run, each instance is restarted once through the unit-template path.
