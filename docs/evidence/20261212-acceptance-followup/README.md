# December 12 acceptance follow-up

## Core capabilities

The [compatibility matrix](../../compatibility.md) links the implementation
and test evidence for dynamic resources and client operations, LIST/WATCH
recovery, bounded cache and queue, controller scheduling, CRD/RBAC and lifecycle
helpers, MoonApp, observability and the experimental WASM host. The [December
5 release candidate](../20261205-v0.1.4-draft/README.md) remains a dated
snapshot. The [December 5 full native regression](https://github.com/miik-su/MoonOperator/actions/runs/47495070803)
passed 82/82 at `6a412fd`. The public Mooncakes registry still reports
`miik-su/moonoperator@0.1.3` with Apache-2.0 and matches the
[independent consumer record](../20261128-mooncakes/README.md).

| Capability | Checked implementation and targeted evidence |
| --- | --- |
| Resource registration and dynamic API | [Registry tests](../../../core/resource_test.mbt) and [real API probe](../../../tests/cluster_client/main.mbt) |
| LIST/WATCH and version recovery | [Expired-version recovery](../../../runtime/recovery_test.mbt) and [framing and input checks](../../../watch/adversarial_test.mbt) |
| Bounded cache and queue | [Cache budgets](../../../cache/budget_test.mbt), [queue capacity](../../../queue/capacity_test.mbt) and [delayed heap behavior](../../../queue/heap_test.mbt) |
| Controller scheduling and reconciliation | [Deadline](../../../controller/deadline_test.mbt) and [requeue](../../../controller/timing_test.mbt) tests; workers are cooperative tasks in one process, and successful MoonApp reconciliation schedules another check in 30 seconds |
| CRD, RBAC and lifecycle | [CRD schema](../../../crd/schema_test.mbt), [RBAC rules](../../../rbac/rbac_test.mbt), [owner references](../../../core/ownership_test.mbt) and [finalizer failure paths](../../../controller/finalizer_test.mbt) |
| MoonApp example | Service and lifecycle evidence below, including resource ownership and generation-aware status |
| Safety and observability | [Health](../../../observability/health_test.mbt), [metrics](../../../observability/metrics_test.mbt), [safe event logs](../../../controller/logging_test.mbt) and the [single-replica scope](../../project-scope.md) |
| Scalar WASM host | [Current real-Wasmtime CI](https://github.com/miik-su/MoonOperator/actions/runs/48929603028) and [host limits](../../project-scope.md) |

## MoonApp and published image

The [focused Service workflow](https://github.com/miik-su/MoonOperator/actions/runs/48928720821)
tested commit `250b63bda815c434b74f008a73263054a3fb96c0`. It exercised a
conventional name, a dotted name, a digit-prefixed name and a 64-character
name on three Kubernetes versions. The digit-prefixed MoonApp `1demo`
deployed under its original Deployment name and used Service
`mo-1demo-ae9a84835000600c`. Each of the three clusters verified owner UID,
selectors, Ready EndpointSlices, DNS and an HTTP 200 before and after scaling,
then reconciliation after restart and garbage collection. The [ZIP
receipts](service-artifacts.json) and the [1.35.8](service-v1.35.8.json),
[1.36.4](service-v1.36.4.json) and [1.37.0](service-v1.37.0.json) reports
record the observed results.

The [public v0.1.2 recheck](https://github.com/miik-su/MoonOperator/actions/runs/48928944530)
downloaded and verified the historical assets, verified the signed system
sources, rebuilt the image with the recorded compiler and glibc, and
deployed the public archive in Kind. The [compared image IDs and executable
hashes](v0.1.2-image-comparison.txt) and [deployment result](v0.1.2-kind.json)
were copied from artifact `16596333978` after its SHA-256
`dfe9bb7a8b0872990914275a33ccd138c0709a8b3167656ac9a0247f90f86d37` matched.

## Ubuntu runtime patch

The [Ubuntu security notice](https://ubuntu.com/security/notices/USN-9730-1)
lists fixes for five of the six glibc findings in the December 5 draft.
The [packaging rehearsal](https://github.com/miik-su/MoonOperator/actions/runs/48928941043)
used the signed Ubuntu snapshot from December 12 at commit `9bc372c`. Both
independent amd64 builds produced the same [image ID and executable
hash](patched-image.json). The workflow verified the reloaded image in Kind
1.37.0 and the [signed sources](patched-system-source-manifest.json) that
match the [runtime](patched-runtime-packages.tsv) and
[builder](patched-builder-packages.tsv) package versions. The three downloaded
archives and the [release manifest](patched-release-manifest.json) matched the
[checksum list](patched-release-SHA256SUMS). GitHub artifact `16597356555`
matched SHA-256 `e3165bdbc2b9fdf0237e7cbb8fd375f734d8765709fee7deea24b394fd5adf75`.

Trivy 0.76.2 reported four medium-severity findings with no fixed version
in its December 12 database, now one in glibc and three in OpenSSL. See the
[scan summary and artifact digests](patched-scan.json). This run was a
packaging rehearsal. The previous GitHub drafts and public releases remain
available under their existing status and hashes.

## Real API authentication

The [three-version Kind workflow](https://github.com/miik-su/MoonOperator/actions/runs/48929125667)
verified commit `90d7507` on Kubernetes 1.35.8, 1.36.4 and 1.37.0.
In addition to in-cluster ServiceAccount authentication, both deployed JSON
and YAML kubeconfigs accessed a real ConfigMap using the projected token via
`tokenFile` and the Kubernetes CA. The probe confirmed the same object and
resource version and retained the existing API access, watch and RBAC checks.
See the [artifact receipts](auth-artifacts.json) and
[1.35.8](auth-v1.35.8.json), [1.36.4](auth-v1.36.4.json) and
[1.37.0](auth-v1.37.0.json) reports.

## Projected token expiry

[Kind job 150612205977](https://github.com/miik-su/MoonOperator/actions/runs/48968032348/job/150612205977)
ran the [expiry probe](../../../tests/cluster_client/expiry.mbt) at `d822576`
on Kubernetes 1.37.0. The probe requested a 600-second projected ServiceAccount
token. It copied that credential to a Pod-local memory volume so that kubelet
rotation could not mask rejection of the old credential. A TLS-verified GET
succeeded initially. After waiting 600 seconds the probe polled every five
seconds and observed HTTP 401 at 660,224 ms from the start of the first GET.
The projected file had changed. After copying its new contents to the same
path, the same client read the same ConfigMap key and resourceVersion.
[Raw response summary](token-expiry-v1.37.0.json) · [verified archive](token-expiry-artifact.json).

This measures the first observed rejection in one run. It does not establish
a fixed server grace period. The caller issued a new GET after the 401.
No automatic replay of failed writes, active watch renewal or OIDC refresh
was tested. The other two matrix jobs ran ordinary authentication only.
The Windows native transport suite passed 12/12 and the
[default Kind matrix](https://github.com/miik-su/MoonOperator/actions/runs/48967998380)
passed with the optional probe disabled.

## NetworkPolicy on a second CNI

The [successful Cilium rerun](https://github.com/miik-su/MoonOperator/actions/runs/48930398451/job/150490988305)
tested Cilium 1.20.5 on [Kubernetes 1.36.4](cilium-kind-version.json).
The first run hit the shorter wait window. With a bounded 45-second window
per assertion, the same probe and target verified initial access, denial
after removing each required label, and access recovery after restoring each
label. The first observed denial arrived around 35 seconds after the initial
allow checkpoint. This is a convergence observation for that run.
See the [NetworkPolicy report](cilium-network-policy-report.json) and
[artifact receipt](cilium-artifact.json).

## Two-hour Kind soak

[Run 48928937479](https://github.com/miik-su/MoonOperator/actions/runs/48928937479/job/150486161211)
tested source `9bc372c` on Kubernetes 1.37.0 with Calico. The
[raw report](kind-7200s.json) records completion at 7,200,589 ms.
All 120 checks alternated desired replicas between 1 and 2 and observed
generations 3–122. The operator stayed Ready with the same Pod UID and zero
container restarts at each check. Reconciliation checks took 331–558 ms,
including kubectl calls. Process RSS started at 9,216 KiB and ended at
9,308 KiB (+92 KiB). The highest sampled VmHWM was 9,308 KiB. Sampling
cannot exclude transient failures between checks or longer-term growth.

Verified Actions archive `16601699489` SHA-256
`707ad2c984686ad532d0d26121da3577fb87f17fde03cf575a202fca14e0bf84`.
Extracted JSON SHA-256
`9c49e93ea2c51c1d429e2dd36bb6d8fdf575342c31a712963c5d655533fa9bd1`.

## Windows synthetic soak

The [Windows start record](windows-soak-start.json) identifies the separate
24-hour rate-limited workload on commit `863a83d`. Windows shut down on
December 13 at 02:00 China Standard Time (system events 1074, 109 and 13).
The [interrupted journal](windows-interrupted.jsonl) contains 838 observations
from zero to 50,226,165 ms (13 h 57 min 06 s) and 322,885,700 iterations.
Elapsed time and iterations increased throughout. The longest sample gap was
60,017 ms. Journal SHA-256 is `06f1af168fce94be9330f25fc491858a66bee9c9879bdcbef0ebceb9cc3cba04`.
Standard error was empty. No final report was produced, so queue drain and
final cache size could not be verified. Windows reports RSS as unavailable.

A separate attempt started December 13 at 08:37:18 UTC with the same verified
binary and 10,000 iterations/s limit. Windows shut down again at 00:02 on
December 14, China Standard Time (events 1074, 109 and 13). The
[second journal](windows-interrupted-20261214.jsonl) has 445 samples through
26,642,690 ms and 219,880,400 iterations. Both counters increased at each
sample, with a maximum interval of 60,017 ms. Standard error was empty and
no completion report was written. Journal SHA-256 is
`d5c0539aeeedd9596a8443a458c885127a72509a6e4d2430634dcc99e42af0c6`.
Each attempt must meet the 86,400-second target independently.
