# MoonApp leadership, request handling and runtime pin · December 18

The Windows x64 native check with warnings denied and five selected tests
passed with moonc 1.0.0-rc1+3c0520448 and 0.10.17+d971670cd. The same files
are selected in both Linux workflows.

```sh
moon check --target native --deny-warn
moon test cmd/moonapp/lease_wbtest.mbt cmd/moonapp/review_wbtest.mbt --target native
```

These cover the locally observed expiry clock, a renewal resetting the
observation interval, stale-write conflict, admission UID and decisions,
ordered conversion and mixed-kind rejection, plus a loopback request after
duplicate-key rejection.

## Two candidates in Kind

On [d15d8ff](https://github.com/miik-su/MoonOperator/commit/d15d8ffadb1126dba28be451a07b2fd532703911)
the [Service matrix](https://github.com/miik-su/MoonOperator/actions/runs/50320542476)
passed on 1.35.8, 1.36.4 and 1.37.0. Only the
[1.37.0 job](https://github.com/miik-su/MoonOperator/actions/runs/50320542476/job/155221934029)
also ran the election check. It found the Lease holder by pod UID, deleted
that pod, observed a different holder, scaled the managed Deployment down
to one and observed reconciliation back to three. The job recorded:

```json
{"holder_changed":true,"candidates":2,"drift_repaired":true}
```

The [first production image job](https://github.com/miik-su/MoonOperator/actions/runs/50319711208/job/155219029511)
encountered HTTP 503 from the Ubuntu snapshot service before reaching Kind.
The independent Service matrix uses the hash-verified v0.1.2 runtime with
freshly built executables. This tests the code, not a new distribution image.
There was no partition or fencing test.

## API server webhooks

The [first HTTPS test](https://github.com/miik-su/MoonOperator/actions/runs/50320819322/job/155222906715)
reached the review server but got HTTP 404. Adding `?timeout=5s` to the
loopback regression reproduced the failure. [12564f2](https://github.com/miik-su/MoonOperator/commit/12564f22b57551ac8830f43018547c2b666bab7c)
matches the exact path independently of the query. Both local SDKs passed
the five cases with that regression. The [1.37.0 job](https://github.com/miik-su/MoonOperator/actions/runs/50321799622/job/155226307851)
then reported:

```json
{"holder_changed":true,"candidates":2,"drift_repaired":true}
{"admission_denied":true,"admission_allowed":true,"conversion_preserved_uid_and_spec":true}
```

The API server used HTTPS to a TLS sidecar with an ephemeral test certificate.
It rejected a whitespace-only image with the webhook's denial message,
accepted a valid server-side dry run and returned a stored v1 MoonApp at
v1alpha1 with matching UID and spec. Schemas were identical. The test did
not exercise production trust rotation, mutation or schema migrations.
The [Service matrix](https://github.com/miik-su/MoonOperator/actions/runs/50321799622)
passed across all three versions. Only 1.37.0 ran the webhook and failover steps.

## Wasmtime

The [prior gate](https://github.com/miik-su/MoonOperator/actions/runs/50319711078)
reported [0691](https://osv.dev/vulnerability/RUSTSEC-2026-0691),
[0692](https://osv.dev/vulnerability/RUSTSEC-2026-0692) and
[0693](https://osv.dev/vulnerability/RUSTSEC-2026-0693) on Wasmtime 50.0.4.
All three OSV records list 50.0.5 as fixed on the 50.x line.
The [exact-version gate](https://github.com/miik-su/MoonOperator/actions/runs/50320542578)
and [host job](https://github.com/miik-su/MoonOperator/actions/runs/50320542511)
passed after updating the pin and archive digest. The query covers the
Wasmtime crates.io package only.

## Memory evidence

The [65-second fixture](../20261218-quality/README.md) passed the working set
verifier with `--smoke` and was rejected in full-day mode. This check does
not count as a new 24-hour observation.
