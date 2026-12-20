///|
fn record(rv : String, holder : String) -> @core.Resource raise {
  @core.Resource::from_json({
    "apiVersion": "coordination.k8s.io/v1",
    "kind": "Lease",
    "metadata": {
      "name": "moonoperator",
      "namespace": "demo",
      "uid": "lock",
      "resourceVersion": rv,
    },
    "spec": { "holderIdentity": holder, "leaseDurationSeconds": 15 },
  })
}

///|
test "standby must observe a full interval without a renewal" {
  let seen : Observation = { version: "", since: 0L, }
  assert_true(seen.eligible(record("1", ""), 10L))
  assert_false(seen.eligible(record("2", "a"), 50L))
  assert_false(seen.eligible(record("2", "a"), 15049L))
  assert_false(seen.eligible(record("3", "a"), 15050L))
  assert_true(seen.eligible(record("3", "a"), 30050L))
}

///|
async test "only a successful versioned Lease update can start a leader" {
  let api = @client.Client::new(req => {
    assert_eq(req.verb, "PUT")
    assert_eq(
      req.path,
      "/apis/coordination.k8s.io/v1/namespaces/demo/leases/moonoperator",
    )
    assert_eq(
      @core.field(@core.field(req.body, "metadata"), "resourceVersion"),
      Json::string("1"),
    )
    { code: 200, body: record("2", "a").json(), retry_after_seconds: None, }
  })
  let deadline = Ref(0L)
  ignore(claim(api, record("1", ""), "a", deadline))
  assert_true(deadline.val > @async.now())
  let other = Ref(0L)
  let conflict = @client.Client::new(_ => {
    code: 409,
    body: Json::null(),
    retry_after_seconds: None,
  })
  assert_true(
    try claim(conflict, record("1", ""), "b", other) catch {
      @core.Api(409, _) => true
      _ => false
    } noraise {
      _ => false
    },
  )
  assert_eq(other.val, 0L)
}

///|
test "slow successful claims retain the next full PUT budget" {
  for elapsed in [0L, 1999L, 2000L, 2500L, 2999L, 3000L, 3100L] {
    let delay = renewal_delay(8000L, elapsed)
    let next = elapsed + delay.to_int64()
    assert_eq(next, if elapsed > 3000L { elapsed } else { 3000L })
    assert_true(next + RequestBudget.to_int64() < 8000L)
  }
}

///|
async test "a missed renewal window cannot start a write" {
  let called = Ref(false)
  let api = @client.Client::new(_ => {
    called.val = true
    fail("unexpected PUT")
  })
  let deadline = Ref(@async.now() + 3000L)
  assert_true(
    try claim(api, record("2", "a"), "a", deadline) catch {
      _ => true
    } noraise {
      _ => false
    },
  )
  assert_false(called.val)
}

///|
test "renew preserves acquisition metadata and takeover increments once" {
  let first = record("1", "")
  let held = first.with_field("spec", next_spec(first, "a", "t1"))
  let renewed = next_spec(held, "a", "t2")
  assert_eq(@core.field(renewed, "acquireTime"), Json::string("t1"))
  assert_eq(@core.field(renewed, "leaseTransitions"), Json::number(0.0))
  let taken = next_spec(held.with_field("spec", renewed), "b", "t3")
  assert_eq(@core.field(taken, "acquireTime"), Json::string("t3"))
  assert_eq(@core.field(taken, "leaseTransitions"), Json::number(1.0))
}
