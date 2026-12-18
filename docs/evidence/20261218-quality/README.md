# Restricted YAML and Windows memory sampling · 2026-12-18

Windows x64, transport change `573109c`, process sampler `83bdca9` and Linux
profile guard `e90103f`. No public interface changes with the CI interface
generator (0.10.17).

Both moonc 1.0.0-rc1+3c0520448 and 0.10.17+d971670cd passed format and
strict native checks and the four selected tests below. The async dependency
still emitted an MSVC C4005 warning for EINVAL when compiling native stubs.

```sh
moon fmt --check
moon check --target native --deny-warn
moon test --target native transport/kubeconfig_test.mbt transport/kubeconfig_wbtest.mbt transport/config_test.mbt transport/port_test.mbt
```

The YAML cases exercise quoted and inferred scalars, forbidden tags and
aliases, duplicate and complex keys, multiple documents and 64/65 levels.
RC1 also passed both cases in `transport/origin_test.mbt` with loopback
access. The redirect case had failed inside the network-restricted sandbox.

## Windows working set

Run on RC1 in PowerShell from the module root.

```powershell
$env:MOONOPERATOR_SOAK_SECONDS = "65"
$env:MOONOPERATOR_SOAK_RATE_LIMIT = "10000"
moon run tests/soak --target native --release
```

The [synthetic model](soak-input.json) generated 415,200 iterations in
65,028 ms. The [report](soak-report.json) records 14,000 injected failures,
14,000 retries, zero pending keys and 1,000 cached objects after draining.

| [Journal](soak-progress.jsonl) elapsed ms | Working set KiB | Process peak KiB |
| ---: | ---: | ---: |
| 0 | 9,228 | 9,228 |
| 60,007 | 10,240 | 10,292 |
| 65,015 | 10,192 | 10,292 |

This verifies the initial, periodic and final sample paths only. The separate
Linux-only `tests/memory_profile` rejected Windows as expected. This run
does not establish 24-hour memory stability or measure GC live heap.
