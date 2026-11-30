# Windows uncapped soak runtime panic

The second Windows run used `a57a978a3089092c7713dbbb9d09a3a09b38519e`.
The [journal](soak-progress.jsonl) retained 524 samples with increasing
elapsed time and iterations. The last sample was at 31,380,323 ms
with 2,144,823,200 iterations. A [runtime panic](panic.txt) was logged
about 35 seconds later. The process did not write a final report, so
queue drain and final cache state are unverified. The retained event is
a failed run. [Machine-readable record](result.json).

The count was close to the signed 32-bit boundary. The pinned async
runtime uses 32-bit counters for coroutine and timer IDs, but the panic
trace does not identify the failing operation. In an isolated release build
of the same dependency, seeding both counters at 2,147,483,600 and running
10,000 timeouts completed successfully. The original soak workload also
completed a three-second run after seeding its iteration counter and both
async counters at 2,147,483,600. It reached iteration 2,147,630,971 and
drained its queue. These short results did not reproduce the panic at
the boundary. The cause of the long-running failure remains unresolved.

Revision [`9268917`](https://github.com/miik-su/MoonOperator/commit/9268917c22e107293d24096938387ebc3d92d833)
adds a 10,000-iteration-per-second ceiling for runs longer than one hour.
This keeps the day-long test below the observed iteration range while still
exercising duplicate admission, faults and queue drain. It leaves the
normal short throughput probe uncapped and does not change the operator
runtime. A three-second Windows native check completed 19,200 iterations,
recorded retries, drained to zero pending keys and retained 1,000 cached
objects. The new 24-hour run is a paced stability test. Its result is
reported separately.
