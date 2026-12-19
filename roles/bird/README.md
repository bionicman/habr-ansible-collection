# BIRD

Installs BIRD 3 from the signed CZ.NIC repository on Ubuntu Noble and Resolute.
The role configures the repository for the host's APT architecture and uses
the packaged `bird.service`.

| Variable | Default | Purpose |
| --- | --- | --- |
| `bird_config` | `{}` | Options for the role's native BIRD template. An empty mapping skips configuration deployment. |
| `bird_service_manage` | `true` | Enable, start and reload the service. Set to `false` to install or render configuration without those service actions. |

```yaml
- hosts: routers
  roles:
    - role: habr.linuxhost.bird
      vars:
        bird_config:
          router_id: 192.0.2.8
          kernel:
            ipv6:
              export:
                source: RTS_OSPF
                prefixes:
                  - 2001:db8::9/128
                preferred_source: 2001:db8::8
          ospf:
            ipv6:
              area: 0
              interfaces:
                service-lo:
                  stub: true
                wg-backhaul-v6:
                  type: ptmp
                  cost: 10
                  strict_nonbroadcast: true
                  neighbors:
                    - fe80::2
```

A nonempty `bird_config` renders all of `/etc/bird/bird.conf`. Set `kernel.ipv4`
or `kernel.ipv6` to create the corresponding kernel channel. A channel defaults
to `import none` and `export none`. An explicit `export` block takes a nonempty
list of exact `prefixes`, an optional route `source` and an optional
`preferred_source`.

Set `ospf.ipv4` or `ospf.ipv6` to create the corresponding OSPFv3 instance.
Each instance takes an interface mapping and an optional `area` (default
`0`). Interface options include `type`, `cost`, `stub`, `strict_nonbroadcast`
and `neighbors`. Both address families use IPv6 link-local OSPFv3 peers.

The role runs `bird -p` before replacing the config. In check mode it previews
the repository when Deb822 support is available, and configuration/service
changes when BIRD is already installed. Package installation and parser
validation run on apply.

The Ansible role is MIT licensed. The derived BIRD template retains the
upstream copyright and uses GPL-2.0-or-later. See [COPYING](templates/COPYING).
