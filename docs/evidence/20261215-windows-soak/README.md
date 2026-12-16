# Windows 24-hour synthetic soak · 2026-12-15

**Passed in one process.** The run started on December 14 at 20:32:08
and finished on December 15 at 20:32:08 Beijing time (UTC+8). The
[launch record](run.json) identifies the executable by SHA-256 and the
[probe source](https://github.com/miik-su/MoonOperator/blob/863a83d875bd8293197ec9dbfa19f25e27465ef1/tests/soak/main.mbt).
The [earlier interrupted attempts](../20261212-acceptance-followup/README.md#windows-synthetic-soak)
contributed no samples or elapsed time.

| Check | Observed |
| --- | ---: |
| Duration / target | 86,400,018 / 86,400,000 ms |
| Iterations | 554,400,800 |
| Successful reconciliations | 536,517,417 |
| Injected transient failures / retries | 17,884,000 / 17,884,000 |
| Pending keys after draining | 0 |
| Final cached objects / capacity | 1,000 / 1,000 |
| Encoded cache size | 110,890 bytes |
| Samples / largest interval | 1,441 / 60,017 ms |

The [input model](soak-input.json) enqueues each key twice and injects a
transient failure every 31 attempts per key, starting at attempt zero.
Iterations count load generation. Reconciliation counts also include work
during shutdown. The [journal](soak-progress.jsonl) matches every sample in
the [final report](soak-report.json). Time and iterations increased at each
sample, ending at 86,400,008 ms. Standard error was empty and the JSON on
standard output matched the report.

To reproduce the workload, use the recorded source and run
`moon run scripts/release-validation.mbtx -- soak 86400` on a host that
stays online. The default cap for this duration is 10,000 iterations/s.
Throughput depends on the host. This synthetic test uses no Kubernetes API.
Windows did not provide Linux RSS measurements. Encoded cache size cannot
establish process memory usage or rule out leaks.

## SHA-256

```text
0515de10134e394c9ea1a2542d8a96e14ecdc9e65b33ab2e42317624c6387251  soak-input.json
ff38676b6b3569c400866f109b8f133cfbb02d1cf17c6afae0c1f74d5650ab58  soak-progress.jsonl
5594aa1724fa3257ef8dc0d8547f2f8175cd3a30c379df8a577742f263161f72  soak-report.json
```
