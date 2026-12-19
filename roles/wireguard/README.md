# WireGuard

Installs `wireguard-tools`, renders declarative `wg-quick` interface profiles,
and enables their systemd units. The role manages only interfaces declared in
`wireguard_interfaces`; it does not discover peers, generate keys, mutate
netfilter, enable forwarding, configure NAT, or remove unmanaged profiles.
Profiles named in `wireguard_absent_interfaces` are explicitly stopped,
disabled, and removed; no implicit directory cleanup is performed.

Private and preshared keys are input data and belong in Ansible Vault. Profiles
are written to the stock systemd unit's `/etc/wireguard` directory with mode
`0600`. Secret-bearing tasks and profile diffs are hidden. `SaveConfig` is
always false.

```yaml
wireguard_interfaces:
  - name: wg-production
    addresses:
      - 192.0.2.5/32
      - 2001:db8::5/128
    listen_port: 51820
    private_key: "{{ vault_wireguard_private_key }}"
    mtu: 1420
    peers:
      - name: backup-production-fra-0.example.net
        public_key: "{{ wireguard_backup_public_key }}"
        endpoint: 192.0.2.20:51820
        allowed_ips:
          - 192.0.2.6/32
          - 2001:db8::6/128
        persistent_keepalive: 0

wireguard_absent_interfaces:
  - wg-production-old
```

Each interface requires a unique `name` and a `private_key`. Addresses, the
listen port, and peers are optional. Peer names are optional comments. Each
peer requires a public key. If set, listen port, MTU and keepalive are integers.
MTU defaults to 1420. The value `0` for keepalive leaves it disabled.

## Applying changes

The role stages all profiles in a private temporary directory under
`/etc/wireguard` so the packaged AppArmor policy permits `wg-quick strip`.
This checks that wg-quick can read the profile. The actual interface
startup validates WireGuard settings and applies addresses and routes.

A changed profile interrupts that interface. The old profile stays in place
until the active unit stops. If the new profile fails to start, the role
restores the previous file and starts it again if the unit was active. A failed
first install removes the new profile. In a multi-interface run, interfaces
that have already converged keep their new configuration. Explicit removals
run after the desired units start.

`table` accepts `auto` and `off`. With `auto`, wg-quick derives routes from
`AllowedIPs`; default routes also configure routing policy and firewall rules.
With `off`, interface addresses can still create connected routes. Direct
interface reload is insufficient to reconcile changed addresses or routes.

Check mode predicts file and available unit changes without staging, configuring
the kernel, or stopping interfaces. Apply on a Linux host with systemd and
kernel WireGuard support. Keep management access independent of any tunnel that
will be restarted.
