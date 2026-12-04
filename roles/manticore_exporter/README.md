# manticore_exporter

Install and run the [standalone Manticore exporter](https://github.com/netgineer/manticore-exporter)
under a dedicated system account. It reads Manticore over local SQL on port
9306 and exposes Prometheus metrics on `/metrics`.

| Variable | Default | Description |
|----------|---------|-------------|
| `manticore_exporter_url` | `''` | HTTPS URL of the executable for the target architecture. Required. |
| `manticore_exporter_sha256` | `''` | Expected SHA-256 digest of the executable. Required. |
| `manticore_exporter_listen_address` | `127.0.0.1:9247` | HTTP bind address. Restrict access to the collector before binding to a network address. |

The role uses `habr.linuxhost.systemd_unit`. It restarts the exporter when its
binary or unit changes. The Manticore service remains independently managed.
