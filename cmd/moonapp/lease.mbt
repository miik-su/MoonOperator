///|
let lease_type : @core.ResourceType = {
  gvk: { group: "coordination.k8s.io", version: "v1", kind: "Lease", },
  scope: Namespaced,
  plural: "leases",
}

///|
priv struct Observation {
  mut version : String
  mut since : Int64
}

///|
/// Observe an unchanged record locally. Never compare clocks across pods.
fn Observation::eligible(
  self : Observation,
  lease : @core.Resource,
  now : Int64,
) -> Bool raise {
  let rv = lease.resource_version()
  guard !rv.is_empty() && !lease.deleting() else {
    fail("invalid election Lease")
  }
  if self.version != rv {
    self.version = rv
    self.since = now
  }
  let spec = @core.field(lease.json(), "spec")
  match @core.field(spec, "holderIdentity") {
    Null | String("") => true
    String(_) => {
      guard @core.field(spec, "leaseDurationSeconds") is Number(15.0, ..) else {
        fail("unexpected election Lease duration")
      }
      now - self.since >= 15000L
    }
    _ => fail("invalid Lease holder")
  }
}

///|
/// Use the resourceVersion from the last read/write as the update precondition.
async fn claim(
  api : @client.Client,
  lease : @core.Resource,
  id : String,
  deadline : Ref[Int64],
) -> @core.Resource {
  let start = @async.now()
  let stamp = @core.rfc3339(@env.now().reinterpret_as_int64() / 1000L).replace_all(
    old="Z",
    new=".000000Z",
  )
  let candidate = lease.with_field("spec", {
    "holderIdentity": id,
    "leaseDurationSeconds": 15,
    "renewTime": stamp,
  })
  let saved = @async.with_timeout(3000, () => api.update(lease_type, candidate))
  guard !saved.resource_version().is_empty() &&
    saved.resource_version() != lease.resource_version() &&
    !saved.deleting() &&
    @core.field(saved.metadata(), "uid") == @core.field(lease.metadata(), "uid") &&
    @core.field(@core.field(saved.json(), "spec"), "holderIdentity") ==
    Json::string(id) &&
    @core.field(@core.field(saved.json(), "spec"), "leaseDurationSeconds") ==
    Json::number(15.0) &&
    @async.now() < start + 8000L else {
    fail("Lease update not confirmed")
  }
  deadline.val = start + 8000L
  saved
}

///|
async fn acquire(
  api : @client.Client,
  ns : String,
  id : String,
  deadline : Ref[Int64],
) -> @core.Resource {
  guard !id.is_empty() &&
    id.length() <= 128 &&
    id.iter().all(c => c.is_ascii_digit() || (c >= 'a' && c <= 'f') || c == '-') else {
    fail("MOONOPERATOR_LEADER_ID must be a pod UID")
  }
  let seen : Observation = { version: "", since: 0L, }
  for ;; {
    let lease = @async.with_timeout(3000, () => {
      api.get(lease_type, ns, "moonoperator")
    })
    if seen.eligible(lease, @async.now()) {
      try {
        return claim(api, lease, id, deadline)
      } catch {
        @core.Api(409, _) => ()
        err => raise err
      }
    }
    @async.sleep(2000)
  }
}

///|
/// Any failed renewal cancels the surrounding task group, including workers.
async fn renew(
  api : @client.Client,
  lease : @core.Resource,
  id : String,
  deadline : Ref[Int64],
) -> Unit {
  fn revoke() {
    deadline.val = 0L
  }
  defer revoke()
  let mut current = lease
  for ;; {
    @async.sleep(3000)
    guard @async.now() + 3000L < deadline.val else {
      fail("Lease renewal window lost")
    }
    current = claim(api, current, id, deadline)
  }
}
