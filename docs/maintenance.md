# Maintenance contract and open gates · 2026-12-20

The project remains a MoonBit Kubernetes Operator framework. Maintenance favors
correctness, recovery, public API usability, bounded diagnostics and accurate
distribution evidence. [Experimental election and review modes](moonapp-ha.md)
are source examples outside existing releases. No registration form or personal
application information is maintained in this repository.

| Work item | Current disposition | Completion evidence / next action |
| --- | --- | --- |
| Complete custom-source snapshot admission | Implemented | runtime/model_test.mbt preserves data and rejects missing RV/unfinished pagination before publication |
| Client response and LIST integrity | Implemented | Typed identity, malformed LIST metadata and duplicate-key handling verified in the November 21 focused checks |
| Watch resource recreation | Implemented | Both change predicates admit a new UID with the same resource version or generation |
| Duplicate/recreation/410 fault model | Implemented | runtime/model_test.mbt verifies final UID/state, disappeared-key delivery and independent namespace Stores |
| In-flight conflict and event storm | Implemented | controller/storm_test.mbt checks final revision and actual write count |
| Bounded error/latency diagnostics | Implemented | Fixed exception classes and cumulative buckets; observability/metrics_test.mbt; timing contract in observability.md |
| CRD/RBAC usability | Improved | Naming/root-schema/all-version guards and CRD regressions; real API remains authoritative |
| Separate public API consumer | Implemented | examples/consumer uses a local workspace, runs two idempotent attempts and preserves metadata |
| Test models and licenses | Documented | test-models.md and ../LICENSING.md identify synthetic inputs and artifact-specific rights |
| Source archive integrity | Verified | Actual ZIP paths and ten notice payloads checked. Bundled async/YAML license texts match resolved modules |
| Container distribution evidence | Verified for the recorded amd64 image | Installed package/source versions, 94 copyright records, ten matching notice files, executable SHA-256 and native linkage. [Evidence](evidence/20261121-redistribution/README.md) |
| Experimental Wasmtime host | Pinned to 50.0.5 | Check the exact release archive digest, OSV query and ten host cases for each pin. The [earlier probe](evidence/20261216-quality/README.md#wasmtime-correction) used 50.0.4. |
| Distribution and vulnerability coverage | Partial | All installed Ubuntu package sources mapped and downloaded. A byte-matched map confirms the selected archive members. Production exports one filesystem layer and the verified Ubuntu sources are bundled locally. The audited image uses the pinned scalar UTF runtime. Source delivery and builder-component obligations for a formal release remain open |
| Full native regression | Available, not executed in this maintenance pass | Manual release-validation workflow; targeted testing was explicitly requested |
| Synthetic and real-cluster soak | Verified for these workloads | [One-hour Linux](evidence/20261128-soak-followup/README.md) and [two-hour Kind](evidence/20261212-acceptance-followup/README.md#two-hour-kind-soak) runs include RSS. The [second 24-hour Windows synthetic run](evidence/20261219-working-set/README.md) verified 1,441 working set samples, queue drain and cache size. |
| Multi-version Kubernetes/CNI/auth | Partially verified | Kind 1.35.8, 1.36.4 and 1.37.0 with Calico 3.33.0 passed. [Reports](evidence/20261128-kind-compatibility/README.md). Other versions, CNIs and identity providers remain open |
| Mooncakes library release | Versioned | Verify each published version with an independent consumer and no source override. [Registry](https://mooncakes.io/docs/miik-su/moonoperator) |

Use the [bug form](https://github.com/miik-su/MoonOperator/issues/new?template=bug.yml)
for reproducible public defects. Follow [SECURITY.md](../SECURITY.md) for
sensitive findings. Link the fix and focused regression to the report.
For each meaningful change, record the problem, resulting behavior, affected
public API/docs, narrow verification and remaining limitations. Keep separate
substantive commits. Issue/PR labels may distinguish bug/security/reliability/
test/documentation/compatibility/release; labels and commit counts are not quality
evidence by themselves. Review dependency changes against original sources and
update source/image inventory and notices together.

Before release, run the manually selected full regression and longer probes,
verify the real deployment from clean instructions, inspect the actual archive,
and test the published package in a clean module without workspace overrides.
Do not infer a pass from a configured workflow or an older source SHA. Preserve
failed observations and dated successful raw snapshots under evidence/.
