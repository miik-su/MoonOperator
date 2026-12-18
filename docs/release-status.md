# Delivery status

Core and example control loops are implemented with focused local and public CI
verification. The original multi-stage implementation plan is reflected in
roadmap.md; compatibility.md states the supported subset for each capability.

## Public image and current development evidence

The latest public Linux amd64 image is
[v0.1.2](https://github.com/miik-su/MoonOperator/releases/tag/v0.1.2).
Its [public acceptance record](evidence/20261125-v0.1.2/README.md) covers
anonymous asset downloads, SHA-256 checks, a matching rebuild and deployment
on Kubernetes 1.37.0 in Kind. The
[v0.1.3 draft evidence](evidence/20261125-v0.1.3-draft/README.md) covers candidate
builds and draft assets. The focused Linux CI for controller retry changes is
linked from the [November 26 test record](evidence/20261126-mooncakes/README.md).
The Mooncakes 0.1.3 library passed a clean consumer install and run after
publication. See the [registry verification](evidence/20261128-mooncakes/README.md).

The [v0.1.4 draft evidence](evidence/20261205-v0.1.4-draft/README.md) covers
matching independent builds, the reloaded Linux amd64 candidate in Kind,
Ubuntu-signed corresponding sources and five verified draft attachments.
The candidate includes Ubuntu's OpenSSL `3.0.13-0ubuntu3.18` update. The
v0.1.4 public download and rebuild check follows publication.

## Changes on main after the draft

- [December 16 quality checks](evidence/20261216-quality/README.md) cover the
  corrected Wasmtime version probe and ten cases on the current **50.0.4** pin.
- [Dual-SDK verification](evidence/20261216-rc1/README.md) covers strict native
  and WASM guest checks on RC1 and 0.10.17.
- [December 17 regressions](evidence/20261217-recovery/README.md) cover idle
  watch renewal, JSON depth errors and API server ports.
- [December 18 checks](evidence/20261218-quality/README.md) cover single-pass
  kubeconfig parsing and Windows working set sampling.

These results apply to the recorded source revisions. The draft image has
not been rebuilt with these changes.

## Earlier validation

Earlier bounded evidence is archived in
[the November 13 follow-up](review-followup-20261113.md) and
[permanent Linux snapshots](evidence/20261113-linux/README.md).
Earlier code source 31d7390 passed
[native](https://github.com/miik-su/MoonOperator/actions/runs/43416752124),
[WASM](https://github.com/miik-su/MoonOperator/actions/runs/43416752053) and
[Kind](https://github.com/miik-su/MoonOperator/actions/runs/43416752043), including
independent six-case memory observations, Calico enforcement and scoped
ownership-adoption admission. [Same-source raw reports](evidence/20261113-linux/31d7390/README.md)
are permanent. Earlier optional-adoption probes failed because the test assumed
an admission plugin that Kubernetes 1.37 does not enable by default; the final
acceptance explicitly enables it and proves both denied and permitted paths.

Namespace-migration source 3572f1b passed
[native](https://github.com/miik-su/MoonOperator/actions/runs/43599908948),
[Kind](https://github.com/miik-su/MoonOperator/actions/runs/43599908952) and
[WASM](https://github.com/miik-su/MoonOperator/actions/runs/43599908961).
The subsequent 70c2b07 was README-only and skipped CI. Neither older source is
presented as execution evidence for new November 18 maintenance code.
Maintenance source `6235a5f` passed
[native](https://github.com/miik-su/MoonOperator/actions/runs/44331915192),
[Kind](https://github.com/miik-su/MoonOperator/actions/runs/44331915265) and
[WASM](https://github.com/miik-su/MoonOperator/actions/runs/44331915170).
See [maintenance evidence](evidence/20261118-maintenance/README.md) for original
reports, the initial archive failure, and the exact scope of each result.

Protocol hardening source `39f6383` passed [Kind acceptance](https://github.com/miik-su/MoonOperator/actions/runs/44730507863).
The [native job](https://github.com/miik-su/MoonOperator/actions/runs/44730507770)
passed the test stages and failed the OSV advisory gate for the older Wasmtime
50.0.1 pin. The [November replacement and OSV result](evidence/20261121-protocol/README.md)
are historical and do not establish advisory status for the current pin.

On source `457c794`, the [focused Linux native workflow](https://github.com/miik-su/MoonOperator/actions/runs/44881119471)
[experimental WASM probe](https://github.com/miik-su/MoonOperator/actions/runs/44881119458),
and [Kind acceptance](https://github.com/miik-su/MoonOperator/actions/runs/44881119467)
all passed. [Protocol and Wasmtime evidence](evidence/20261121-protocol/README.md)
records the test scope, original reports and archive digests.

Collection-scope and archive-notice revision `7c16596` passed
[native](https://github.com/miik-su/MoonOperator/actions/runs/44882516711),
[Kind](https://github.com/miik-su/MoonOperator/actions/runs/44882516781) and
[WASM](https://github.com/miik-su/MoonOperator/actions/runs/44882516742).
[Same-source Windows and CI evidence](evidence/20261121-scope-license/README.md)
records 16 targeted models on each native host, package notice bytes on both
archive readers, and the Kubernetes/Calico versions actually exercised.

Container and compatibility revision `471a658` passed both pinned Kind jobs,
focused native checks and the optional WASM probe. The production image includes
the Ubuntu glibc fix for USN-9065-1. [Image security and compatibility evidence](evidence/20261121-container/README.md)
records the OS scan, remaining package findings, corresponding source checks and
successful Kubernetes 1.36.4 and 1.37.0 acceptance with Calico 3.33.0.

Redistribution revision `13c0492` passed the native link audit, image and source
ZIP notice verification, and both pinned Kind jobs. The
[distribution review evidence](evidence/20261121-redistribution/README.md)
verifies three exact Ubuntu source signatures and retains the vendor recheck
for all 14 previous CVEs.

Production layer revision `a66ca59` passed the amd64 single-layer image audit,
both Kind jobs, native checks and the optional WASM check. The
[layer and source-bundle evidence](evidence/20261122-production-layers/README.md)
records the exact installed Ubuntu packages, source TAR and remaining SDK
source provenance.

Production UTF revision `ce94fb5` passed the native link audit, release-mode
Unicode framing, focused native tests, WASM and both Kind jobs. The
[scalar UTF evidence](evidence/20261122-scalar-utf/README.md) matches the
audited executable to the tested Kind image and records its package recheck.

Historical public evidence:

- [Linux native checks](https://github.com/miik-su/MoonOperator/actions/runs/42444225315)
  passed for 3313b41.
- [Kind MoonApp acceptance](https://github.com/miik-su/MoonOperator/actions/runs/42444225161)
  passed for 3313b41: create/update, owned Deployment/Service, drift repair,
  restart recovery and garbage collection under the generated Role.
- [Linux WASM probe](https://github.com/miik-su/MoonOperator/actions/runs/42444225190)
  passed for 3313b41: actual compiled MoonBit guest and bounded Wasmtime 50.0.1.
- [Expanded real-API Client and MoonApp acceptance](https://github.com/miik-su/MoonOperator/actions/runs/42445725470)
  passed for 704ac68: in-cluster CA/token, actual Client CRUD, merge PATCH,
  paginated snapshots, stale-update 409, forbidden namespace 403, live watch and
  the MoonApp lifecycle. Its first run exposed omitted TypeMeta in built-in LIST
  items, fixed with a regression before this successful rerun.
- Windows fixed-data observations and a 10-second fault/duplicate load run are
  retained under evidence/. No full test suite was run.
- `moon package` succeeds offline and produces the 0.1.0 source archive under
  `_build/publish` in that earlier validation.

[GitHub Release v0.1.0](https://github.com/miik-su/MoonOperator/releases/tag/v0.1.0)
provides the experimental Linux amd64 application image and its corresponding
sources. The [release evidence](evidence/20261123-release/README.md) records
the tested artifact, package scan and both Kubernetes results.

[GitHub Release v0.1.1](https://github.com/miik-su/MoonOperator/releases/tag/v0.1.1)
provides the reproducible Linux amd64 image and corresponding sources. Two
independent Ubuntu 24.04 runners produced identical image IDs and layer
digests. The released archive passed the focused Kind deployment check.
See the [v0.1.1 release evidence](evidence/20261125-v0.1.1/README.md).

Remaining work for broader support includes real-cluster runs beyond two hours,
memory investigation and additional Kubernetes/CNI/auth matrices. The module namespace is
`miik-su/moonoperator`, migrated from `mik1e80/moonoperator` on November 14.
Internal imports, generated interfaces and the current source SBOM use the new
name. Historical raw observations keep their original source identity. Selecting
this namespace does not establish Mooncakes authentication or publication rights.
HA/Lease, admission/conversion webhooks and a general JSON guest ABI are outside
this single-replica release scope. Scalar Wasmtime hosting remains experimental.

The native Docker image can be built after
`moon build cmd/moonapp --target native --release`; install CRD/RBAC
using cmd/manifests and config/operator.yaml in the same namespace. CI creates
and deletes only the explicitly named disposable Kind cluster.

Default Docker builds select the production stage; it excludes client-probe.
The separate acceptance stage requires a release build of tests/cluster_client.
Ubuntu is digest-pinned and runtime APT packages use a dated archive snapshot.
CI retains the exact installed package list alongside Kind version evidence.
Short Linux RSS observations now cover six fresh read-only containers at
128/256/512 MiB. The [one-hour Linux synthetic run](evidence/20261128-linux-soak/README.md)
records process RSS along with the workload and observed limits. Full regression
and longer runs remain manual. Earlier API migration is in review-followup-20261108.md.
