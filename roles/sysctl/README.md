# Sysctl

Manage a complete, role-owned `/etc/sysctl.d/90-ansible.conf` and the matching
live kernel values. The role is independent of host topology and workloads.

## Contract

`sysctl_config` is a flat mapping from sysctl names to string or numeric values.
It defaults to `{}`. Dots in YAML mapping keys are ordinary characters.
String values are trimmed. Quoted boolean-like strings use the same
normalization as `ansible.posix.sysctl`: `y`, `yes`, `on`, `true`, and `t`
become `1`, while `n`, `no`, `off`, `false`, and `f` become `0`. Native YAML
booleans are rejected; use an explicit numeric value or a quoted string.

```yaml
sysctl_config:
  'net.ipv4.neigh.default.gc_thresh1': 2048
  'net.ipv4.neigh.default.gc_thresh2': 8192
  'net.ipv4.neigh.default.gc_thresh3': 32768
```

The role owns the entire file. It refuses to overwrite an existing
`90-ansible.conf` without its ownership header. It applies only declared keys to
the running kernel; it does not run `sysctl --system`. Removing a key removes it
from the file, but does not reset its current kernel value. To change a live
value, declare the replacement explicitly.

Ansible replaces same-named mappings from different `group_vars` and
`host_vars` by default. Consumers that need layered values must use separate
variable names and compose the final map with `combine` in an explicit order.
Before moving a key from another persistent file, remove its old definition;
later files such as `99-sysctl.conf` can override this file during boot.
