# Focused verification

No full suite was run. Each feature was tested using its package or one file:
resource ownership, path encoding, authentication validation, loopback HTTP,
byte-split Watch/410, atomic cache replacement, queue dedup/delay, worker failure
release, manager registration, lifecycle helpers, schema/RBAC, fake conflicts,
MoonApp idempotence and drift repair. `moon check --target native`, `moon fmt`
and `moon info --target native` check types/format/interfaces without full tests.

Real-cluster release gate: on disposable Kind follow README, then verify
MoonApp create/update/delete, owned child GC, child drift, restart, API outage,
expired watch and 403 reporting. Check /readyz before/after initial LIST. Run
under the generated Role rather than cluster-admin. Fake tests do not prove
server admission or GC behavior. The implemented `scripts/kind-e2e.mbtx` has
passed the MoonApp lifecycle under a dedicated ServiceAccount. The additional
cluster Client probe exercises actual CRUD, merge PATCH, paginated snapshots,
optimistic conflicts, forbidden namespace access and watch delivery. It passed
in run 42445725470 after the real-server TypeMeta compatibility fix. Exact links
and revisions are retained in release-status.md.

New targeted regressions cover omitted LIST TypeMeta, Retry-After, non-JSON proxy
failures, oversized responses, peer closure on cancellation, four-worker key
exclusion/draining, YAML configuration, finalizer failures, safe logs and schema
versions. Experimental WASM execution is a separate opt-in probe. Fixed dataset
benchmarks and a 10-second bounded fault load report are recorded in evidence/.
The [one-hour Linux run](evidence/20261128-linux-soak/README.md) retains timed
RSS samples and final cache and queue checks. Short Linux RSS observations are in
[the November 13 archive](evidence/20261113-linux/README.md); encoded cache
budgets, process peak RSS and container limits remain separate measurements.

The manual `release-validation.yml` workflow is excluded from push checks. Its
full-native option invokes `moon run scripts/release-validation.mbtx -- full`
and retains stdout, stderr, toolchain, source SHA, exit code and test totals.
Its soak option supports 60 seconds or one hour. For a suitable local runner,
`moon run scripts/release-validation.mbtx -- soak 86400` requests 24 hours with
minute-by-minute progress in `soak-progress.jsonl`. A GitHub-hosted job has a
six-hour limit, so use a local runner for a single 24-hour process. The Kind
workflow's manual `soak-seconds` input adds a live Kubernetes 1.37.0 check.
The [allocator comparison and live result](evidence/20261128-soak-followup/README.md)
record the tested workload and measurements.

In the manual Kind workflow select `token-expiry` for the Kubernetes 1.37.0
job. Allow an extra 10–15 minutes. In `cluster-client-report.json`, check
`token_expiry.expired_status` equals 401 and `projection_changed`,
`same_client_recovered` and `same_resource_version` are true. A null
`token_expiry` means the optional probe did not run. The acceptance Pod
uses its own projected token and memory volume. No external token is required.

The maintenance fault suite adds runtime/model_test.mbt, controller/storm_test.mbt,
observability/metrics_test.mbt and crd/generator_test.mbt. They verify final data,
write counts, preservation on failure and cumulative metric semantics rather
than only compilation or queue size. Model provenance/invariants are in
test-models.md. The separate consumer compiles and runs public APIs without
Kubernetes; native CI also audits the actual source ZIP. Image CI retains actual
installed package/copyright evidence with missing items explicitly recorded.
