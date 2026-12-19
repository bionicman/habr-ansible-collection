# Squid

Installs Ubuntu's Squid package and optionally manages
`/etc/squid/conf.d/90-ansible.conf`. The packaged configuration and systemd
unit stay in place. Tested on Ubuntu 26.04 (Resolute).

| Variable | Default | Purpose |
| --- | --- | --- |
| `squid_package` | `squid` | Set to `squid-openssl` for the OpenSSL variant on Ubuntu 24.04 (Noble). |
| `squid_configuration` | `null` | Raw Squid configuration for the managed drop-in. |
| `squid_proxy` | `null` | Authenticated forward proxy with one or more HTTP or HTTPS listeners. Mutually exclusive with `squid_configuration`. |
| `squid_auth_passwd` | `null` | Precomputed htpasswd entries as `{user, hash}` mappings. Required for `squid_proxy`. An empty list writes an empty file and revokes all configured users. A null value skips file management. |
| `squid_service_manage` | `true` | Enable and start the packaged service, and reload after a successful drop-in or password-file change. |

On a fresh system with default variables, the role installs and starts Squid
with Ubuntu's port 3128 and its packaged access policy, which denies external
proxy requests. Leaving both configuration variables null skips drop-in
management, including leaving an existing drop-in in place.

## Authenticated HTTP and HTTPS forward proxy

On Ubuntu 24.04 (Noble), select `squid-openssl` as shown below. On Ubuntu
26.04 (Resolute), keep `squid_package: squid` and install the `squid-openssl`
add-on separately to provide the OpenSSL binary.

```yaml
squid_package: squid-openssl
squid_proxy:
  listeners:
    - listen: "0.0.0.0:3129"
      transport: https
      tls_certificate: /etc/squid/tls/fullchain.pem
      tls_private_key: /etc/squid/tls/privkey.pem
    - listen: "10.0.0.5:3130"
      transport: http
      allowed_client_cidrs:
        - 10.0.0.0/24
  denied_destination_cidrs:
    - 198.51.100.0/24
squid_auth_passwd:
  - user: example
    hash: "{{ example_proxy_password_hash }}"
```

Each listener needs a unique socket address and an explicit `http` or `https`
transport. Provision the certificate and key separately for HTTPS listeners.
Use HTTP only on a trusted network or through a secure tunnel. Basic
authentication credentials are visible on the connection to an HTTP proxy.

External clients must use a managed listener and authenticate. A nonempty
`allowed_client_cidrs` list restricts access to its listener. All listeners
share the same user file and destination restrictions. The destination ACL
blocks loopback, private, carrier-grade NAT and link-local networks, plus the
CIDRs in `denied_destination_cidrs`. The packaged safe-port and CONNECT
restrictions apply first. The managed proxy does not cache responses.

A listener with `listen: "3128"` and `transport: http` applies the configured
authentication and ACLs to the packaged listener. It requires the packaged
`http_port 3128` directive. When this listener is omitted, the generated
drop-in denies external requests on port 3128. The package's earlier
localhost exception still applies to loopback clients.

The password entries use the same `user` and `hash` fields as the Nginx role.
Generate bcrypt hashes interactively with `htpasswd -nB example` and store
the hash part. Apache MD5, SHA-256 crypt, and SHA-512 crypt hashes are also
accepted. The role writes `/etc/squid/ansible.htpasswd` as `root:proxy` with
mode `0640` and omits the entries from Ansible task and diff output. Squid
caches successful Basic authentication for one minute.

## Verification

A changed drop-in or password file notifies the Ansible handlers to run
`squid -k parse` before reloading. A parse failure stops the play and leaves
the candidate on disk for correction. Check mode reports intended changes
without running the parser. On a fresh system, it defers file and service
management until the package exists.
