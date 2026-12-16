# Strict compiler checks · December 16

Source [70f91bc](https://github.com/miik-su/MoonOperator/commit/70f91bc376f1386614855df8fefdf79ee334a3a6).
The [earlier quality report](../20261216-quality/README.md) describes the
previous source revision. It remains available for comparison.

## Local Windows results

| Compiler | Native check with warnings denied | WASM guest check with warnings denied | Format check | Native selection | WASM build |
| --- | --- | --- | --- | --- | --- |
| 1.0.0-rc1+3c0520448 | Pass | Pass | Pass | 17/17 | Pass |
| 0.10.17+d971670cd | Pass | Pass | Pass | 17/17 | Pass |

Run from the repository root with the selected SDK first on PATH.

```sh
moon fmt --check
moon check --target native --deny-warn
moon check examples/wasm_validator --target wasm --deny-warn
moon test --target native internal/strictjson/parse_wbtest.mbt \
  core/identity_test.mbt core/typed_test.mbt core/redaction_test.mbt \
  core/resource_test.mbt controller/finalizer_test.mbt queue/queue_test.mbt \
  watch/watch_test.mbt transport/http_test.mbt transport/kubeconfig_test.mbt \
  examples/moonapp/drift_test.mbt
moon build examples/wasm_validator --target wasm
```

These were focused tests. The two SDKs ran the same selection. The pinned
0.10.17 SDK regenerated the tracked Native interfaces with no further diff.
RC1 formats generated interface declarations differently.

## Compatibility details

- Seven legacy derives were replaced with explicit trait implementations.
  Key and GVK equality and hashing include every identity field. Debug output
  uses compact representations. Operator errors show the category and HTTP
  status when applicable, omitting arbitrary message text.
- Four uses of the deprecated JSON depth argument were removed. The internal
  parser scans structural delimiters outside quoted strings before decoding.
  Tests cover accepted depths 64 and 128, the first excess level, escaped
  quotes, malformed JSON and duplicate keys. Kubeconfig JSON keeps its
  64-level bound. Resources, HTTP responses and watch events use 128.
  Excess depth now raises an internal error. Callers should handle parse
  failure without matching the SDK's deprecated depth error constructor.
- The validator exports `abi_version` and `validate` as a foreign library.
  The Linux TLS fixture uses a loopback OpenSSL process, with private keys
  outside the directory serving the response. The original Linux-only
  dependency alert was absent on Windows.

## Linux CI

The [RC1 job](https://github.com/miik-su/MoonOperator/actions/runs/49799598465/job/153427987895)
passed strict Native and WASM checks, formatting, both release CLI builds
and 40/40 selected Native cases. The workspace and isolated registry
examples each reported two attempts, one child update and zero pending keys.
Both RC1 and the [0.10.17 job](https://github.com/miik-su/MoonOperator/actions/runs/49799598557/job/153427989249)
passed the TLS probe with a trusted localhost certificate, an unrelated CA
and a hostname mismatch. Only the trusted matching request succeeded.
The [Wasmtime host job](https://github.com/miik-su/MoonOperator/actions/runs/49799598534)
exercised the rebuilt guest.
