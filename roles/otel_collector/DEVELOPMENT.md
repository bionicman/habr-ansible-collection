# OpenTelemetry Collector Role Development Notes

## Ownership

- The official package owns the executable, service unit, service account, and
  standard `/var/lib/otelcol-contrib` directory.
- The role owns the package-provided native config and environment files after
  opt-in. It does not create a unit or a systemd drop-in.
- The environment template reserves `OTELCOL_OPTIONS` so the upstream unit
  always loads the role-owned native config path.
- Additional state directories are exact consumer declarations; the role does
  not infer storage extensions or queue paths from Collector configuration.

## Validation And Restart

- The config template uses the installed Collector validator before replacing
  the target file.
- When either config or environment changes, the effective target config is
  validated again with the desired runtime environment.
- Both artifacts notify the restart handler. `flush_handlers` occurs only
  after validation, so a failed validation cannot run the handler.
- Check mode cannot validate a candidate template that was not written or use
  a binary from a package that was not installed.

## Package Composition

The role passes its one structured artifact unchanged to
`habr.linuxhost.packages`. Download, checksum verification, target cache
layout, and APT installation remain exclusively in that role.
