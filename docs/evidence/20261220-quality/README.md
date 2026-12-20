# Lease timing and input checks · 2026-12-20

Windows x64 at [f1ac9c7](https://github.com/miik-su/MoonOperator/commit/f1ac9c7968f8a88042f2c0806ced89c1df88be6d).

| moonc | Native check with warnings denied | Format | Selected tests |
| --- | --- | --- | --- |
| 1.0.0-rc1+3c0520448 | Pass | Pass | 11/11 |
| 0.10.17+d971670cd | Pass | Pass | 11/11 |

```sh
moon fmt --check
moon check --target native --deny-warn
moon test cmd/moonapp/lease_wbtest.mbt cmd/moonapp/review_wbtest.mbt cmd/moonapp/config_wbtest.mbt wasm/result_wbtest.mbt wasm/host_test.mbt --target native
```

Regenerating interfaces with 0.10.17 left tracked interfaces unchanged.
The timing test models successful responses at 2,000, 2,500 and 2,999 ms.
A separate test verifies that a candidate with only three seconds left
cannot issue a renewal. The eight-second leadership window remains in place.
Acquisition time and transition counts are checked across renewal and takeover.

Loopback GET requests to both review endpoints returned 405 with Allow POST.
An unknown route returned 404. A valid POST with a timeout query still worked
after duplicate-key rejection. Deep arrays were rejected at both the readiness
threshold and guest-result boundaries.

These focused tests use simulated Lease requests, local HTTP and scalar
fixtures. They do not measure real API latency, cluster failover, TLS or the
external Wasmtime executable. [Earlier Kind evidence](../20261218-election/README.md)
applies to its recorded revisions.
