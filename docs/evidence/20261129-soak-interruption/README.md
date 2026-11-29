# Interrupted 24-hour Windows synthetic soak

The run started from `a57a978a3089092c7713dbbb9d09a3a09b38519e` on
2026-11-28 at 21:59:14 (Asia/Shanghai), targeting one uninterrupted 24-hour
process. The final [journal](soak-progress.jsonl) has 137 valid samples.
Its last entry recorded 8,160,055 ms and 579,327,600 iterations. Sample
times and iteration counts increased throughout the journal. The maximum
sample interval was 60,004 ms.

Windows logged an orderly shutdown request at 00:16:10 on November 29,
followed by system shutdown and a later boot. The process produced no final
report. The exit code and final drain checks are unavailable. This run is
recorded as interrupted. Linux RSS is outside this Windows run's coverage.

The [verification summary](result.json) contains the source commit, binary
digest and event timestamp. A complete rerun needs a host that stays online
for its full duration. The [Linux RSS comparison and live Kind results](../20261128-soak-followup/README.md)
are separate completed runs.
