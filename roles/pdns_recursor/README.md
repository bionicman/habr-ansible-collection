# pdns_recursor

Installs packaged PowerDNS Recursor on Ubuntu Jammy, Noble, or Resolute. APT sources and preferences are supplied by the caller.

| Variable | Default | Purpose |
| --- | --- | --- |
| `pdns_recursor_package` | `pdns-recursor` | APT package name or a full `pdns-recursor=<Debian version>` pin. |
| `pdns_recursor_configuration` | `null` | Native YAML settings mapping for `/etc/powerdns/recursor.d/90-ansible.yml`. Omit it for package-only management. |
| `pdns_recursor_service_manage` | `true` | Enable and start the packaged unit. Changed packages or managed configuration trigger a restart. Set to `false` to leave service activation to the caller. |

The active config must already include `/etc/powerdns/recursor.d`. The role manages just one drop-in and validates the effective configuration before triggering a restart. List settings follow the native Recursor merge rules. An exact matching package and file converge without a restart. On a fresh host, check mode reports package installation and skips operations that depend on its files and unit.

```yaml
- ansible.builtin.include_role:
    name: habr.linuxhost.pdns_recursor
  vars:
    pdns_recursor_configuration:
      incoming:
        allow_from:
          - 127.0.0.0/8
          - ::1/128
        listen:
          - "127.0.0.1:5301"
          - "[::1]:5301"
```
