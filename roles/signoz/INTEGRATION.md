# Ubuntu 24.04 LXD integration plan

Live rollout is intentionally deferred. Use a clean Ubuntu 24.04 amd64 LXD
instance with systemd and a disposable database environment.

1. Provision reachable PostgreSQL with an empty SigNoz database and account.
2. Provision reachable ClickHouse 25.12.5.44 plus Keeper, the configured
   cluster/privileges, and the required `histogramQuantile` executable UDF.
3. Pin Core 0.141.1 and Collector 0.144.9 release URLs/checksums and supply
   complete native Collector and manager/OpAMP configs.
4. Run `habr.linuxhost.signoz` with fresh roots. Repeat once with defaults and
   once in a fresh instance with:

   ```yaml
   signoz_install_root: /home/web/signoz
   signoz_collector_install_root: /home/web/signoz-ingester
   ```

   Pre-create `/home/web` with permissions that allow `signoz` to traverse it;
   record that its owner/mode remain unchanged.
5. Verify both archives and markers, relative `current` symlinks, restrictive
   environment/config permissions, and units whose paths use the chosen roots.
6. Observe the migration ordering: ready, bootstrap, sync up, async up, Core,
   Core readiness, sync check, ingester, Collector readiness. Confirm no
   migrator unit exists.
7. Verify Core/UI on 8080, Core OpAMP on 4320 as configured, OTLP gRPC/HTTP on
   4317/4318, Collector health on 13133, and pprof on 1777 only if enabled.
   Do not modify firewall policy as part of this test.
8. Run the same role inputs a second time. Expect no file, symlink, unit, or
   service changes; repeatable upstream migration commands must succeed.
9. Negative cases: change either requested version, change a checksum, replace
   `current` with a regular file, and remove a marker from a final directory.
   Each case must fail without changing the active symlink or starting the
   ingester.
10. Run fresh-host check mode and confirm it validates/predicts without
    downloads, migration execution, service actions, or readiness requests.

