# December 16 quality follow-up

## Isolated Kubernetes verification

[Service acceptance at dbb2005](https://github.com/miik-su/MoonOperator/actions/runs/49795687851)
passed on [1.35.8](service-v1.35.8.json), [1.36.4](service-v1.36.4.json)
and [1.37.0](service-v1.37.0.json). For `demo-app` only, the probe added
`track=canary` and changed the port to UDP. It checked the patch response,
waited for TCP, compared the full selector with the Pod labels and verified
the original Service UID and clusterIP. Ready EndpointSlices and HTTP 200
with the expected body were checked after repair and scaling. The probe
did not measure outage duration. The other names exercised normal lifecycle
and naming checks. See [field ownership](../../deployment.md#child-field-ownership-and-recovery).

## Native and registry checks

Local Native tests for MoonApp, Fake and transport passed 25/25 with the
pinned SDK. [Drift tests](../../../examples/moonapp/drift_test.mbt) check
one repair write and five quiet passes for each Service mutation, sidecar
and environment preservation, and recovery after clearing a conflict.
[Fake route tests](../../../testing/routes_test.mbt) check all-namespace
LIST and status writes to an object named `status`. Fake does not emulate
admission, selector filtering or garbage collection.

The first consumer change removed an import needed for async execution
by the pinned SDK. The [native rerun](https://github.com/miik-su/MoonOperator/actions/runs/49796334690)
passed after bounding the example with an async timeout. The
[RC1 job](https://github.com/miik-su/MoonOperator/actions/runs/49796334603)
strictly checks the isolated Mooncakes 0.1.3 consumer. The main workspace
passes ordinary RC1 check with 11 warnings. Strict workspace checking
still fails on deprecated APIs and syntax. The pinned compiler rejects the
new derive attribute, and removing explicit JSON depth bounds would change
input limits. Formatting and interface snapshots use the pinned SDK.

## Wasmtime correction

Older host probes hardcoded 50.0.3 even in jobs that installed 50.0.4.
Historical JSON is unchanged. Use the matching workflow and binary checksum
to determine the version for those jobs. The
[new probe](https://github.com/miik-su/MoonOperator/actions/runs/49795688065)
reads the executable version, checks it against `toolchain.json` and
records the verified version. [All ten cases](wasm.json) passed on 50.0.4.

## Verified Actions archive SHA-256

| Artifact ID | Contents | SHA-256 |
| --- | --- | --- |
| 16998696462 | Service 1.35.8 | `ce6a124d92c2c5f7802deb2fdf7b0844343dd73e09e7ce2384dcbdeb203d9f94` |
| 16998057779 | Service 1.36.4 | `75db3d9719a2987cf0892f7a758cef771eb310869be2d668009c1d7b99400606` |
| 16998603069 | Service 1.37.0 | `17aeb7c8afd4efd6dd811d2c44f118112e81e3b885555f16721f9944f3010154` |
| 16996748103 | WASM | `9cd15b68815040bd262b1c1858a8ab1ce7ac06a6bae3563ec814cd2e2ff2f66c` |
