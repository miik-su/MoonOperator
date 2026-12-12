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
[1.37.0](auth-v1.37.0.json) reports. Real token expiry remains unverified.

## Work in progress

The [Windows start record](windows-soak-start.json) captures a sampled
checkpoint from a 24-hour synthetic run on commit `863a83d`.
The Windows probe cannot provide Linux process RSS. The
[two-hour Kind run](https://github.com/miik-su/MoonOperator/actions/runs/48928937479)
uses Kubernetes 1.37.0, Calico and process RSS/peak RSS sampling.
Completed one-hour results are available in the [earlier soak
record](../20261128-soak-followup/README.md). The two longer runs require their
own completion reports. A [Cilium run](https://github.com/miik-su/MoonOperator/actions/runs/48929606453)
exercises the same NetworkPolicy assertions on Kubernetes 1.36.4.
