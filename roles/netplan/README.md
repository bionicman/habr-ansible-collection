# Netplan

Manage one configuration file on hosts with Netplan installed. The role
preserves the other files under `/etc/netplan` unless `netplan_cloudinit` is
explicitly set to `false`.

Pass a native Netplan document in `netplan_config`. Use a separate filename for
settings that extend an existing configuration.

```yaml
netplan_config_file_name: 90-ansible.yaml
netplan_config:
  network:
    version: 2
    ethernets:
      nic:
        accept-ra: true
```

Before replacing an existing configuration file, the role makes an Ansible
backup alongside the configuration and reports its path. By default it runs `netplan generate` after
writing the file. If generation fails, it restores the previous file or
removes the rejected file if no previous file existed, then fails the play.
Set `netplan_apply: true` to apply the change to the running network.
Applying the configuration can interrupt active network connections.
The role skips writing a file when no network settings are supplied.

Existing callers can still use `netplan_config_ethernets`,
`netplan_config_bonds`, `netplan_config_vlans`, and `netplan_config_bridges`.
A nonempty `netplan_config` takes precedence. In legacy interface entries,
`dhcp4`, `dhcp6`, and `accept_ra` can be set inside the interface mapping.
Ethernet entries also accept `match.name` for matching interface names.

```yaml
netplan_config_file_name: config.yaml
netplan_config_ethernets:
  - uplink:
      match:
        name: "en*"
      dhcp4: true
      accept_ra: true
```

In check mode the role previews file changes and skips Netplan commands.
