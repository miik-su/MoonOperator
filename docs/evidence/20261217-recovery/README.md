# Watch renewal and input validation · December 17

The runtime changes and CI checks are at [b6d7697](https://github.com/miik-su/MoonOperator/commit/b6d769777f0155c0cf6f8b595e1bcf3201222890).
Windows Native checks with warnings denied, formatting and the following
20 cases passed on both 1.0.0-rc1+3c0520448 and 0.10.17+d971670cd.

```sh
moon test --target native runtime/renewal_wbtest.mbt runtime/recovery_test.mbt runtime/capacity_test.mbt watch/renewal_test.mbt watch/watch_test.mbt controller/depth_test.mbt transport/port_test.mbt transport/http_test.mbt transport/origin_test.mbt transport/kubeconfig_test.mbt internal/strictjson/parse_wbtest.mbt observability/health_test.mbt
```

The simulated clock tests cover the 55-second threshold, quiet renewals,
an early close, retained resourceVersion and warning count. Opening a socket
alone does not clear backoff. Repeated short connections still back off.
The [recovery policy](../../observability.md) describes the live timer.

The [additional opt-in probe](../../../tests/watch_idle/main.mbt) at
`45ab6d2` ran on Windows RC1 with a loopback HTTP server. Reproduce it with
`moon run tests/watch_idle --target native`. The server flushes headers and
a blank line before waiting. An earlier fixture buffered headers and hit
the connection timeout, so that attempt could not measure idle renewal.
The [completed sample](idle.json) observed 60,010 ms idle and 1 ms between
ending the response and reading the next request. Both requests used
`idle-rv`, with one LIST, zero fault reconnects and zero reconnect warnings.
The gap is a single local observation, not a latency guarantee.

Additional regressions check a deep HTTP response over loopback, excessive
nesting in a Watch record, and a controller that receives invalid resource
JSON and terminates the attempt with no retry. Explicit API ports are
checked before transport I/O, including IPv6 and in-cluster configuration.
The JSON depth caps and duplicate-key policy remain unchanged.

Linux results are recorded by [RC1 acceptance](https://github.com/miik-su/MoonOperator/actions/runs/50091320277)
and [pinned Native checks](https://github.com/miik-su/MoonOperator/actions/runs/50091320300).
The optional wall-clock probe was run locally and is excluded from push CI.
