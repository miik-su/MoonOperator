# MoonOperator

A MoonBit-native Kubernetes Operator development framework.

Experimental framework for Kubernetes controller development and testing.
MoonApp defaults to one replica. Current source includes opt-in
[Lease election and MoonApp webhooks](docs/moonapp-ha.md).
The [Kind 1.37.0 record](docs/evidence/20261218-election/README.md)
covers leader replacement and drift repair after pod deletion, HTTPS
admission decisions and same-schema API version conversion.
The [December 20 regression checks](docs/evidence/20261220-quality/README.md)
cover slow Lease responses, webhook method handling and scalar input limits.

| Artifact | Version | Scope |
| --- | --- | --- |
| Main branch | 0.1.4 development | [Service drift repair, co-managed containers and conflict recovery](docs/evidence/20261216-quality/README.md) |
| Mooncakes library | 0.1.3 | Independent consumer example. This version still uses the MoonApp name directly for its Service, including dotted names. |
| Public Linux amd64 image | v0.1.2 | Released from `cbf02c9`. Source checkout changes do not update the image. |

MoonBit module: [miik-su/moonoperator](https://mooncakes.io/docs/miik-su/moonoperator).
GitHub source: [miik-su/MoonOperator](https://github.com/miik-su/MoonOperator).

An independent community project, with no claimed endorsement by Kubernetes or
MoonBit. Third-party names and trademarks belong to their respective owners.
See [security reporting](SECURITY.md), [contributing](CONTRIBUTING.md),
[module boundaries](docs/module-boundaries.md) and the
[security remediation record](docs/security-audit-20261108.md).

## Download the Linux amd64 image

[GitHub Release v0.1.2](https://github.com/miik-su/MoonOperator/releases/tag/v0.1.2)
provides the Docker image archive, matching project and runtime sources,
matching system and compiler sources, and SHA-256 checksums.

Place all five release assets in one directory, then verify and load the image.

```sh
sha256sum --check --strict SHA256SUMS
docker load -i moonoperator-v0.1.2-linux-amd64-image.tar.gz
```

The archive loads as `moonoperator:0.1.2`. Two independent clean Linux amd64
runners produced the same image ID before publication. After publication, a
fresh Linux runner downloaded the public assets, reproduced the published
image ID from the source archive and deployed the downloaded image to Kind.
See the
[deployment instructions](docs/deployment.md#in-cluster-process),
[reproducible build instructions](docs/deployment.md#reproduce-the-image-id)
and the [v0.1.2 release and public acceptance results](docs/evidence/20261125-v0.1.2/README.md).
[Earlier releases](https://github.com/miik-su/MoonOperator/releases) remain available.

The [v0.1.4 draft verification](docs/evidence/20261205-v0.1.4-draft/README.md)
records two matching builds, a Kind deployment, the Ubuntu OpenSSL security
update, and checksums for the draft assets. The public v0.1.2 image predates
that security update. See the
[v0.1.3 draft verification](docs/evidence/20261125-v0.1.3-draft/README.md)
for the previous candidate.

The [December 12 follow-up](docs/evidence/20261212-acceptance-followup/README.md)
records the glibc update in source builds and the matching-source packaging
rehearsal. The linked release downloads retain their original package versions.

For future versions, see [release packaging and GitHub drafts](docs/deployment.md#prepare-a-new-release)
and [public release acceptance](docs/deployment.md#reproduce-the-image-id).

The implementation follows the linked MoonOperator design: dynamic resources,
an injectable Kubernetes client, LIST/WATCH recovery, a bounded cache and work
queue, and idempotent reconciliation. See [the roadmap](docs/roadmap.md).

Released images remain single-replica builds. See
[compatibility and verification](docs/compatibility.md) before deployment.

## Capabilities and boundaries

- Dynamic CRUD/status/merge PATCH, response identity checks, bounded pagination
  and verified bearer/CA transport.
- Scope-checked LIST/WATCH recovery, UID-safe cache updates, bounded queues and cooperative controllers.
- Finalizer/ownership helpers, constrained CRD/RBAC generation and the MoonApp example.
- Fixed-cardinality metrics, safe events and optional bounded scalar WASM validation.

One cooperative event loop per process. The optional two-pod deployment uses
one active reconciler and a standby. Stores are local and not thread-safe.
Independent watches of the same GVK require separate Stores.
A namespaced informer checks LIST objects and Watch events against its configured
namespace before cache or queue admission. An empty namespace selects all
namespaces for namespaced resources. Kubernetes RBAC defines what the credentials
may access. No generated complete Kubernetes SDK, discovery, exec/OIDC or
client-certificate authentication, generic webhook generator, or general JSON
guest ABI is provided. ResourcesApplied does not mean Pod Ready. See the
[scope contract](docs/project-scope.md) and [CRD/RBAC subset](docs/crd-rbac.md).

## Source toolchain

Use `moonc v1.0.0-rc1+3c0520448` for development. Install from the
[official MoonBit download page](https://www.moonbitlang.com/download) and
verify the compiler with `moon version --all`. The pinned Linux CI checks
source build, core tests, the workspace example and a clean installation of
the published package. [RC1 acceptance workflow](https://github.com/miik-su/MoonOperator/actions/workflows/acceptance-rc1.yml)

Run these checks from the repository root after dependency resolution.

```sh
moon check --target native --deny-warn
moon check examples/wasm_validator --target wasm --deny-warn
moon fmt --check
```

The [dual-SDK results](docs/evidence/20261216-rc1/README.md) cover RC1
and `0.10.17+d971670cd`. Use the latter for tracked Native interface
snapshots and existing release builds. Both SDKs passed the same 17 focused
Windows tests. See the linked notes for changes to error diagnostics and
JSON depth handling.

## Use the library in another project

In the root of a separate MoonBit module, add the native library dependency.

```sh
moon add miik-su/moonoperator@0.1.3
moon check --target native
```

See [developing your own controller](docs/developing-controllers.md) for public
API imports and [the consumer example](examples/consumer/README.md) for a runnable
ConfigMap reconciliation. The [registry verification](docs/evidence/20261128-mooncakes/README.md)
records the clean install, source archive checksum and observed result.

## Start without a cluster

Use the [source toolchain](#source-toolchain), clone this repository and enter its root.
The separate consumer module resolves the library from a local
workspace; it needs no credentials, Kubernetes, Docker or Wasmtime:

```sh
moon update
cd examples/consumer
moon check --target native
moon run cmd/main --target native
```

Expected result: two reconciles, one annotation update, unrelated annotation
preserved, pending=0. This is Fake-transport evidence, not real API admission.
See [the example](examples/consumer/README.md) and
[developing your own controller](docs/developing-controllers.md).
Return to the repository root before the commands below.

## Test data and results

See [测试数据与结果展示 / Test inputs and results](docs/test-results.md) for
benchmark tables, ten-second load observations, WASM case outcomes, archived
Kind reports and reproducible synthetic input models. Each CI run also displays
its own Markdown summary and downloadable raw reports. The
[scope and license checks](docs/evidence/20261121-scope-license/README.md) record
the source revision, targeted model results and actual source ZIP checks.
The [November 13 review follow-up](docs/review-followup-20261113.md) links retained
Linux container memory limits, actual Calico/RBAC decisions, TLS rejection and
queue-scale evidence, and states the remaining release checks.
The [test model catalog](docs/test-models.md) distinguishes input provenance,
invariants, actual evidence and untested scope. A historical green source revision
does not mean newer code was rerun. The [one-hour Linux synthetic soak](docs/evidence/20261128-linux-soak/README.md)
records queue drain, cache bounds and the original RSS rise. The [follow-up](docs/evidence/20261128-soak-followup/README.md)
compares Linux allocators after streaming the samples and records a one-hour
real Kind run. A subsequent [two-hour Kind run](docs/evidence/20261212-acceptance-followup/README.md#two-hour-kind-soak)
on Kubernetes 1.37.0 completed 120 scaling checks with zero operator restarts.
Process RSS rose from 9,216 to 9,308 KiB over that window.
The [24-hour Windows synthetic soak](docs/evidence/20261215-windows-soak/README.md)
completed 554,400,800 iterations in one process. The queue drained to zero
and the cache retained all 1,000 objects. This run used synthetic resources
and did not measure process RSS. A later [65-second Windows check](docs/evidence/20261218-quality/README.md)
verified current and peak working set sampling at startup, after one minute
and at shutdown. A [second full-day run](docs/evidence/20261219-working-set/README.md)
recorded 1,441 samples and a peak Windows working set of 11,916 KiB across
560,207,800 iterations. The queue drained and all 1,000 objects remained cached.
The [full native regression](https://github.com/miik-su/MoonOperator/actions/runs/47495070803)
passed 82 tests on December 5. See [the load guide](docs/benchmarks.md) for
the opt-in longer probes and how to read their results.

## MoonApp on a development cluster

The cluster example requires the [source toolchain](#source-toolchain), kubectl
and a disposable development cluster. The archived image rebuild uses its
recorded SDK. Native source builds have Linux and Windows evidence. Kind passed with Kubernetes 1.35.8, 1.36.4 and 1.37.0 on
amd64 using Calico 3.33.0. See the [compatibility results](docs/evidence/20261128-kind-compatibility/README.md). macOS and other cluster combinations remain unverified. The
commands below use the `default` namespace on a disposable development cluster.
Check the active context before applying the bundle. An authorized administrator
installs the cluster-scoped CRD. The in-cluster path uses a dedicated
ServiceAccount as described in [deployment](docs/deployment.md#in-cluster-process).

```sh
kubectl config current-context
moon update
moon check --target native
MOONOPERATOR_NAMESPACE=default moon run cmd/manifests --target native > install.json
kubectl --namespace default apply -f install.json
kubectl wait --for=condition=Established crd/moonapps.moonoperator.dev --timeout=60s
kubectl proxy --address=127.0.0.1 --port=8001
```

In separate terminals:

```sh
MOONOPERATOR_NAMESPACE=default moon run cmd/moonapp --target native
```

Apply and verify from the other terminal.

```sh
kubectl --namespace default apply -f config/moonapp.yaml
kubectl --namespace default wait --for=condition=ResourcesApplied moonapp/demo-app --timeout=90s
kubectl --namespace default get deployment/demo-app service/demo-app
```

MoonApp creates owned Deployment/Service resources, updates spec/status
idempotently and repairs drift every 30 seconds. `ResourcesApplied=True` checks
the resource reconciliation. To check the workload too, run
`kubectl --namespace default rollout status deployment/demo-app --timeout=120s`.
For dotted or long MoonApp names, read `.status.serviceName` after reconciliation
and use that value to locate the Service. Deployment and label compatibility,
conflict handling and access commands are in the [child names and Service guide](docs/deployment.md#moonapp-child-names-and-service-access).
Existing same-name children are never adopted by default. The generated workload
requires a non-root image and applies seccomp, dropped capabilities, disabled
privilege escalation and resource limits. The bundled example uses a pinned
non-root NGINX image on port 8080; arbitrary images must meet this contract.
For a different namespace or PowerShell syntax, see the [local deployment guide](docs/deployment.md#local-process).
To clean up the example, run `kubectl --namespace default delete moonapp/demo-app`
and stop the local operator and proxy. Kubernetes garbage-collects the owned
children. CRD removal affects all instances and requires a separate administrator
operation.

The local process uses the loopback proxy when neither a kubeconfig override
nor in-cluster configuration is present. Set `MOONOPERATOR_KUBECONFIG` to a JSON
or restricted YAML kubeconfig file for HTTPS
bearer authentication (`MOONOPERATOR_KUBECONFIG_JSON` remains an alias).
YAML is validated and decoded in one pass. Use a single document with
nonempty string keys, no duplicates, anchors, aliases or explicit tags.
Quote numeric or boolean-looking tokens to keep them strings. Relative
CA/tokenFile paths resolve against that file. In-cluster ServiceAccount config
is selected via `KUBERNETES_SERVICE_HOST/PORT`; mounted tokens are reread per
request. The [real expiry probe](docs/evidence/20261212-acceptance-followup/README.md#projected-token-expiry)
on Kubernetes 1.37.0 observed HTTP 401 with the old token and a successful
GET using the same client after file replacement. Callers decide whether to
retry a failed operation. To reproduce, enable `token-expiry` in the
[manual Kind workflow](https://github.com/miik-su/MoonOperator/actions/workflows/kind.yml).

YAML aliases/custom tags/duplicate keys, exec auth, client certificates
and embedded CA data are unsupported. TLS verification cannot be disabled.
Explicit API ports must contain 1–5 ASCII digits with a value of 1–65535.
HTTPS origins may omit the port. In-cluster configuration defaults to 443.
Use brackets for IPv6 literals in URLs.

Diagnostics default to `127.0.0.1:8080/healthz`, `/readyz`, `/metrics`; readiness
waits for cache synchronization and degrades after a known watch disconnect
longer than 180000 ms by default (`MOONOPERATOR_MAX_DISCONNECTED_MS=0` disables
this extra threshold). A quiet connected Watch is not considered stale.
The live informer renews a 60-second Watch on clean EOF after at least
55 seconds without logging a reconnect warning or increasing failure backoff.
Short streams and network errors still back off. [Recovery checks](docs/evidence/20261217-recovery/README.md)
See public `pkg.generated.mbti` files for exact package APIs.
Metrics include reconcile outcomes/durations, retries, watch reconnects and API
duration/counts, bounded latency buckets and fixed error categories.
Structured event logs exclude raw server errors and credentials. Metric timing
is defined in [diagnostics](docs/observability.md); it excludes queue wait.
The in-cluster example exposes port 8080 on the pod interface. The generated
bundle includes the diagnostics NetworkPolicy. For monitoring,
label both the monitoring namespace `moonoperator.dev/diagnostics-access=true`
and its client pod `moonoperator.dev/diagnostics-client=true`. A NetworkPolicy
capable CNI is required; default Kind does not prove traffic enforcement.
The dedicated acceptance workflow uses Calico 3.33.0 and records actual
allow/deny/recovery; this does not prove other CNI enforcement.
See [review changes and migration](docs/review-followup-20261108.md).

The [experimental WASM host](wasm/README.mbt.md) executes a compiled MoonBit
validator under pinned Wasmtime limits. [Benchmark and load probes](docs/benchmarks.md)
are explicit opt-in commands. See [release status](docs/release-status.md) for
verified CI evidence and remaining production release gates.

Only focused tests are necessary for a change, for example:

```sh
moon test queue/queue_test.mbt --target native
moon test transport/http_test.mbt --target native
moon test examples/moonapp/operator_test.mbt --target native
```

License: Apache-2.0. Dependencies: moonbitlang/async 0.22.5 (Apache-2.0) and
moonbit-community/yaml 0.0.8 (MIT). See [licensing/distribution scope](LICENSING.md),
[third-party notices](THIRD_PARTY_NOTICES.md), [security policy](SECURITY.md) and
[maintenance gates](docs/maintenance.md). Test models are synthetic Kubernetes
resources/events and WAT fixtures. No AI model weights are distributed.
The source ZIP audit checks included notices
byte for byte and compares the bundled async and YAML licenses with the resolved
dependencies. The [container security and redistribution guide](docs/container-distribution.md)
describes the OS scan, binary linkage evidence, source-package versions and
remaining obligations for distributing a built image. The
[image and compatibility evidence](docs/evidence/20261121-container/README.md)
identifies the earlier CI image, package findings and both Kind test results.
The [redistribution evidence](docs/evidence/20261121-redistribution/README.md)
records verified Ubuntu source signatures, the observed Linux linker inputs,
the bundled license checks and the Canonical CVE status recheck. The
[Ubuntu source manifest and linker map](docs/evidence/20261122-source-link/README.md)
cover the 94 installed packages and distinguish selected archive members
from unused linker inputs. The [single-layer production evidence](docs/evidence/20261122-production-layers/README.md)
records the final filesystem export and the verified Ubuntu source bundle.
The Linux amd64 release profile uses the pinned scalar UTF runtime and system
allocator. The [release rebuild instructions](docs/deployment.md#rebuild-the-release-image)
show how to build the same profile.
