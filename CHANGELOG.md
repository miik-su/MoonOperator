# 0.1.4

## On main after the draft build

- Schedule Lease renewal from the previous request start and retain acquisition
  metadata. Return 405 for unsupported methods on review routes. Reject nested
  JSON before decoding the disconnect threshold and guest results.

- Require Wasmtime 50.0.5 for RUSTSEC-2026-0691, -0692 and -0693.
- Add opt-in MoonApp Lease election and a separate loopback review server.

- Run native and WASM guest checks with warnings denied on RC1 and 0.10.17.
  Verify the actual Wasmtime version in the host probe.
- Renew clean watch streams after at least 55 seconds without increasing
  fault counters or backoff. Short disconnects retain retry protection.
- Classify excessive JSON nesting as Invalid, validate explicit API server
  ports and return accurate HTTP reason phrases on diagnostic endpoints.
- Decode restricted kubeconfig YAML during validation in one pass. Reject
  non-finite plain numbers and empty mapping keys.
- Sample Windows working set and lifetime peak in synthetic load runs.

## Draft build

- Use Ubuntu's OpenSSL 3.0.13-0ubuntu3.18 update in the Linux amd64 image.
- Check runner boot hashes and signed matching source archives before creating a draft.
- Require Wasmtime 50.0.4 for the optional WASM host and verify its upstream archive SHA-256.

- MoonApp generates portable Service names for dotted, digit-prefixed and long
  names. Deployment names and existing short instance labels are preserved.
- Reconciliation checks both children for conflicts before writing, and
  reports the applied Service name in `status.serviceName`.
- Kind exercises actual Service DNS, Ready EndpointSlices and HTTP access for
  conventional, dotted and long MoonApp names.

# 0.1.3

Package the Linux amd64 image and corresponding sources after independent
builds agree. Generate the release manifest and SHA-256 list before uploading
and verifying the GitHub draft assets.

# 0.1.2

Use the reusable release workflows to compare independent Linux amd64
builds and verify the public image against a rebuild from its source archive.
Release version and build timestamp come from the module and source commit.
Public acceptance resolves the release tag and asset digests from GitHub.

# 0.1.1

Pin the image configuration, history and filesystem timestamps to the release
source commit. Build at a stable logical source path and compare two clean
Linux amd64 runners before exporting the image and its matching sources.

# 0.1.0

Publish the experimental Linux amd64 application image with corresponding
project, runtime and system sources. The release profile uses the system
allocator and a minimal application filesystem. Release evidence records the
image hash, matching sources, Kind acceptance and package scan.

Use the pinned scalar UTF runtime in audited Linux container builds. Require
the link map to exclude both optional SIMD UTF SDK objects and verify
release-mode Unicode framing.

Export one final production filesystem layer and keep bootstrap trust in a
build-only mount. Verify the portable Ubuntu source bundle against the signed
package inventory.

Archive authenticated corresponding-source coverage for the installed Ubuntu
packages. Check selected native archive members using a byte-matched GNU link
map, and retain exact exclusions for two public fingerprint scan matches.

Capture the Linux production executable linkage and verify its image hash.
Bundle mimalloc, simdutf and libbacktrace notices and check them in both the
source ZIP and production container. Archive Ubuntu source signature and
Noble CVE recheck results.

Update inherited Ubuntu packages from a fixed snapshot and enforce the Noble
glibc security minimum. Record installed package source identities, startup
linkage and a dated OS scan. Verify Kind 1.36.4 and 1.37.0 with Calico 3.33.0.
Keep CI images on workers and publish evidence files.

Enforce informer collection scope on LIST and Watch input, and reject blank
custom-source bookmarks before dispatch. Verify the source ZIP's seven notice
payloads and compare bundled async/YAML with their resolved license copies.

Update the optional Wasmtime runtime and its verified Linux archive to 50.0.3
after the advisory gate detected new findings for 50.0.1.

Reject malformed LIST metadata and duplicate snapshot keys before returning or
publishing a snapshot. Check the identity of successful single-resource API
responses. Treat a changed UID as a new resource in Watch predicates, including
when the generation is unchanged.

Maintenance 2026-11-18: reject incomplete/unversioned custom Source snapshots
before cache publication; add duplicate/UID/410/namespace and in-flight conflict
models; preserve existing duration series while adding fixed latency histograms
and safe exception categories; validate CRD names/root schema/all version IDs;
add a separate public-API consumer; audit actual source ZIP paths/notices and
collect installed image copyrights. Clarify test-model provenance, deployment,
licensing and capability boundaries. Full regression/long soak/publication remain
unexecuted manual release gates; see docs/maintenance.md.

2026-11-14: migrate the unpublished module and all internal imports from
`mik1e80/moonoperator` to `miik-su/moonoperator`; regenerate public interfaces
and the current source SBOM. Historical test snapshots retain original identity.
Mooncakes account authentication and publication are separate pending steps.

Review 2026-11-13: stdout-only read-only container memory probe, independent
image/cluster/memory jobs, retained failure states and six memory-limit cases;
explicit API-group/subresource RBAC checks; actual Calico traffic enforcement;
token reread after simulated expiry and negative CA/hostname TLS acceptance.
Add optional ownership-adoption permission probes, bounded 24-hour soak counters
and periodic RSS evidence, and a manual-only full-regression/long-soak workflow.
Full regression and hours/day runs have not been executed in this review.
See docs/review-followup-20261113.md and permanent Linux evidence.

Follow-up code review: redact Resource Debug, explicit FinalizeResult outcomes,
scope-aware owner references, deny implicit MoonApp adoption, preserve unrelated
owners, require watch RVs, separate cache/queue/LIST capacity failures, bound
malformed-event recovery and LIST bytes, validate constructors/API types/RBAC,
read credentials under a handle byte budget, release-only production image with
separate probes, pinned Ubuntu/APT inputs, local diagnostics and NetworkPolicy,
and non-root workload defaults. API migration: docs/api-design.md.

Security review 2026-11-08: bounded JSON traversal before copying, strict
kubeconfig and request targets, redirect refusal, atomic cache byte budgets and
gauges, reconcile/cleanup deadlines, permanent-error outcomes, strict watch
checkpoints/status codes, source SBOM and Wasmtime advisory checks, pinned and
checksum-verified CI tools, redacted history scanning, private vulnerability
reporting and contribution/module contracts. See docs/security-audit-20261108.md
for targeted evidence, API behavior changes and remaining release gates.

Initial native MoonBit resource/client/watch/cache/queue/controller framework,
lifecycle helpers, CRD/RBAC generators, fake API faults, idempotent MoonApp,
manifest CLI and cache-aware health/metrics.

Continuation: real Kind MoonApp lifecycle acceptance, pinned Wasmtime/MoonBit
guest execution and failure isolation, typed LIST decoding, Retry-After,
concurrent-key/shutdown regressions, finalizer reconciliation, predicates,
typed spec views, multiversion CRDs, restricted YAML configuration, structured
safe logs, duration/counter metrics and recorded native benchmark/load probes.
