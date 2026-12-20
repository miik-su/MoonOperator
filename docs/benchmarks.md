# Reproducible bounded observations

See [the results dashboard](test-results.md) for readable tables, input models,
source revisions and permanent raw snapshots. New CI runs publish their own
summaries and downloadable observations; historical snapshots are not overwritten.

Run `moon run benchmarks/runtime --target native --release`. The JSON report
records compiler, target, runtime platform, dataset size (1,000 objects), worker
count and per-operation iteration counts. It measures resource serialization,
JSON parsing, cache reads/label queries, watch decode, queue throughput and
idempotent fake-client MoonApp reconciliation. Checksums keep work observable.
Times are microseconds from the installed core bench monotonic clock. These are
single-process observations, not a production throughput or latency guarantee.
The fake reconcile timing includes no network or API-server admission.

Run `moon run tests/soak --target native --release` for a 10-second focused load
probe, or explicitly set `MOONOPERATOR_SOAK_SECONDS` in 1..86400 for longer runs.
It repeatedly updates 1,000 objects, injects failures and duplicates, checks
queue capacity and drains on shutdown. A short run cannot establish long-term
stability. Linux reports process RSS/peak RSS initially, every minute and at the
end. Windows samples the same process at the same cadence using
`K32GetProcessMemoryInfo`. Its `working_set_kib` and `peak_working_set_kib`
are separate from Linux `rss_kib` and `peak_rss_kib`. Both peaks cover the
process lifetime. Other platforms label memory unavailable.
No leak-freedom claim is made. The manual release-validation workflow offers
60-second or one-hour runs. See the [completed Linux one-hour run](evidence/20261128-linux-soak/README.md)
for observed RSS and queue state. Use a runner that stays online for a 24-hour
run. Above one hour the probe caps scheduled iterations at 10,000 per second.
A shorter run can opt in with `MOONOPERATOR_SOAK_RATE_LIMIT` (100–10,000).
See the [uncapped Windows failure](evidence/20261130-soak-runtime-panic/README.md).
The [completed 24-hour Windows run](evidence/20261215-windows-soak/README.md)
used the rate cap and verified queue drain and cache size. The cause of the
earlier uncapped panic remains unconfirmed.

For a new Windows working set run, use 86,400 seconds and a 10,000 rate
limit. Keep the process online and preserve the input, progress journal and
final report in one directory. Verify them together after shutdown:

```sh
moon run scripts/verify-working-set.mbtx -- RUN_DIRECTORY
moon run scripts/verify-working-set.mbtx -- docs/evidence/20261218-quality --smoke
```

The default gate requires a full day. It compares every sample to the journal,
checks increasing elapsed time and iterations, positive working set values,
nondecreasing peaks, a maximum 90-second sampling gap, balanced retries, an
empty queue and the final cache size. The explicit smoke mode accepts a
shorter run from one minute. Neither mode tests heap retention or proves
absence of leaks. The December 15 run predates these counters.
The [December 19 full-day report](evidence/20261219-working-set/README.md)
includes the working set journal and passed the default verifier.

The [manual Kind workflow](https://github.com/miik-su/MoonOperator/actions/workflows/kind.yml)
accepts a 60-second, one-hour or two-hour live probe on Kubernetes 1.37.0.
The sample records MoonApp convergence, readiness, operator restarts, and the
operator process's `VmRSS` and `VmHWM` from Linux `/proc/1/status` in KiB.
These values cover the operator process. The Deployment's memory limit and
the CNI apply separately. Check `completed` and the last elapsed time in
`kind-soak-report.json` before claiming a duration passed. The [two-hour report](evidence/20261212-acceptance-followup/README.md#two-hour-kind-soak)
records 120 observations under alternating desired replica counts. Readiness
refers to the operator container. The workload check compares the Deployment
spec and MoonApp status, without requiring each new workload Pod to be Ready.

Separate fresh-container 128/256/512 MiB observations are retained in
[the Linux snapshot](evidence/20261113-linux/README.md). They measure short
snapshot replacement profiles, not elapsed-hours stability.

Recorded Windows observations are kept under `docs/evidence/`; machine CPU
metadata may be unavailable in the process environment and is labeled accordingly.
