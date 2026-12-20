# Windows x64 synthetic soak with working set sampling

**Passed** in one process from December 18, 2026 at 22:47:37 to December 19
at 22:47:37 (UTC+8). The [launch record](run.json) identifies the executable
and [source revision](https://github.com/miik-su/MoonOperator/commit/00c00372dd5a188264c7d64a39342ec93ad69b1f).
The executable SHA-256 matched the recorded hash after completion.

| Check | Observed |
| --- | ---: |
| Report duration | 86,400,036 ms |
| Last memory sample | 86,400,018 ms |
| Samples / largest interval | 1,441 / 60,021 ms |
| Initial / final working set | 10,284 / 4,536 KiB |
| Lifetime peak working set | 11,916 KiB |
| Load iterations | 560,207,800 |
| Successful reconciliations | 542,136,418 |
| Injected failures / retries | 18,072,000 / 18,072,000 |
| Pending keys after drain | 0 |
| Cached objects / encoded bytes | 1,000 / 110,890 |

The [input](soak-input.json) sets a ceiling of 10,000 iterations per second.
All [journal entries](soak-progress.jsonl) matched the [final report](soak-report.json).
Run the full-day verifier from the repository root:

```sh
moon run scripts/verify-working-set.mbtx -- docs/evidence/20261219-working-set
```

For a fresh run, follow the [load guide](../../benchmarks.md) with
`MOONOPERATOR_SOAK_SECONDS=86400` and `MOONOPERATOR_SOAK_RATE_LIMIT=10000`.
Windows working set can decrease when the OS trims resident pages. The
decrease does not establish heap reclamation or rule out leaks. This synthetic
queue/cache test did not run Kubernetes, election or webhooks. See the
[separate Kind checks](../20261218-election/README.md) for those paths.
