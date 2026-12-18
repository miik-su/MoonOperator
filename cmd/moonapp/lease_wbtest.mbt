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
