# MoonBit 1.0 RC1 acceptance verification

On 2026-11-30 (Asia/Shanghai), the acceptance workflow verified commit
`ae4a63365e3d981d34e6e043a03855657aa5ea6f` on Ubuntu 24.04 with
`moonc v1.0.0-rc1+3c0520448` and moon `0.1.20261126`. Both the SDK
and core archive matched the committed SHA-256 records. The
[GitHub run](https://github.com/miik-su/MoonOperator/actions/runs/46440137573)
contains the version, commands and results.

| Check | Linux GitHub Actions | Windows local |
| --- | --- | --- |
| Native source check | Passed | Passed |
| Native release build of MoonApp and manifests | Passed | Passed |
| Core-path tests | 19 passed, 0 failed | 19 passed, 0 failed |
| Independent source-workspace example | Passed | Passed |

The tests exercise resource and cache budgets, pagination, delayed work,
Watch decoding, controller deadlines, recovery, kubeconfig, RBAC,
MoonApp status and reconciliation. The example produced two reconcile
attempts, one child update, one preserved unrelated annotation and zero
pending work. The compiler reported deprecation and unused-import warnings.

On Windows, a separate directory with no source-workspace override
resolved the published `miik-su/moonoperator@0.1.3` from Mooncakes and
ran the same public API example using RC1. The registry reported
Apache-2.0 and the archive checksum matched the earlier publication record.
See the [Mooncakes module](https://mooncakes.io/docs/miik-su/moonoperator)
and [original installation record](../20261128-mooncakes/README.md).

The monthly repository acceptance checks and the 24-hour paced synthetic
run have distinct records. The paced Windows run started on November 30
at 09:30 and recorded its last sample after 7,260,883 ms at 46,285,800
iterations. Windows logged an orderly shutdown just after that sample
and the run produced no final report. The completed
[one-hour Linux and Kind evidence](../20261128-soak-followup/README.md)
remains available.
