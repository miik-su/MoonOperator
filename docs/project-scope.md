# Scope

MoonOperator is an experimental MoonBit dynamic-resource Operator framework.
Core coordination is MoonBit; async HTTP/TLS and YAML reuse the MoonBit ecosystem.
This scope is a capability contract, not a claim of production certification.

| Area | Implemented subset | Explicit exclusion / deployment contract |
| --- | --- | --- |
| Resource/client | Dynamic JSON/typed views, CRUD/status, merge PATCH, bounded consistent LIST | No generated complete SDK or automatic discovery; trusted ResourceType declarations |
| Authentication | Verified HTTPS with system/custom CA, bearer/tokenFile, restricted JSON/YAML kubeconfig, in-cluster SA | No exec, OIDC refresh, client certificates, embedded CA or insecure-skip-TLS |
| Recovery/cache | Scope-checked LIST/WATCH, 410 recovery, atomic bounded snapshots, UID-safe tombstones | Collection checks constrain admission; Kubernetes RBAC authorizes requests. Independent watches of one GVK require separate Stores. No durable queue/cache or streaming initial events |
| Workers | Cooperative concurrency, dedup, backoff, deadlines, finalizers/owners | [MoonApp Lease mode](moonapp-ha.md) permits one active reconciler. No fencing, OS-thread-safe sharing or forced cancellation of arbitrary blocking code |
| CRD/RBAC | Bounded schema subset, equal-schema served versions, explicit namespaced rules | Separate MoonApp validation and identity conversion example. No full OpenAPI validator, generic webhook generation or inferred production permissions |
| MoonApp | Desired Deployment/Service, portable Service names, drift repair and generation-aware conditions | `status.serviceName` identifies the Service when resources are applied. `Ready` stays Unknown without workload observation. [Child name and migration rules](deployment.md#moonapp-child-names-and-service-access) |
| Diagnostics | Fixed metrics/histograms, safe events, cache/disconnect readiness | No built-in auth; trusted network/NetworkPolicy or authenticated proxy required |
| WASM | Optional Wasmtime 50.0.5 scalar ABI v1 | No general JSON guest or cluster credentials; not a full process-RSS/multitenant sandbox |

Library defaults: 10k cache/queue objects, 64 MiB encoded snapshot budget and
1 MiB per cache object. The MoonApp executable uses 1024 objects, 8 MiB total
cache, 256 KiB per object and queue capacity 1024. The example container is
limited to 128 MiB; encoded JSON bytes do not equal total process RSS.

The production image excludes acceptance probes. Its Linux release binary must
be built on Linux; a Windows native build is not an Ubuntu executable. External
workload images and their own runtime readiness/security requirements remain
the deployer's responsibility. See deployment.md and compatibility.md.

The [compatibility matrix](compatibility.md) identifies the tested Kubernetes
and CNI combinations. The public [Linux amd64 v0.1.2 image](evidence/20261125-v0.1.2/README.md)
was rebuilt and deployed in Kind 1.37.0. The [24-hour Windows soak](evidence/20261215-windows-soak/README.md)
verified synthetic queue and cache behavior. Broader Kubernetes and CNI
coverage and 24-hour process RSS measurements remain open. Native
regression results apply to the source revisions identified in the matrix.
The [one-hour synthetic and Kind runs](evidence/20261128-soak-followup/README.md)
record Linux process RSS under synthetic load and sampled real-cluster behavior.
The [Mooncakes library](https://mooncakes.io/docs/miik-su/moonoperator) and
GitHub image releases follow the experimental single-replica scope above.
