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
const LeaseWindow : Int64 = 8000L

///|
const RequestBudget : Int32 = 3000

///|
/// Schedule from the prior PUT start, never from its response time.
fn renewal_delay(deadline : Int64, now : Int64) -> Int32 {
  let due = deadline - LeaseWindow + 3000L
  if due > now {
    (due - now).to_int()
  } else {
    0
  }
}

///|
fn next_spec(lease : @core.Resource, id : String, stamp : String) -> Json raise {
  let spec = @core.field(lease.json(), "spec")
  let fields = match spec {
    Object(m) => m.copy()
    Null => Map([])
    _ => fail("invalid Lease spec")
  }
  let previous = @core.text(@core.field(spec, "holderIdentity"))
  if previous != id {
    fields["acquireTime"] = Json::string(stamp)
    let count = match fields.get("leaseTransitions") {
      None => 0.0
      Some(Number(n, ..)) if n >= 0.0 && n < 2147483647.0 && n == n.floor() => n
      _ => fail("invalid Lease transition count")
    }
    fields["leaseTransitions"] = Json::number(
      if previous.is_empty() {
        count
      } else {
        count + 1.0
      },
    )
  }
  fields["holderIdentity"] = Json::string(id)
  fields["leaseDurationSeconds"] = Json::number(15.0)
  fields["renewTime"] = Json::string(stamp)
  Json::object(fields)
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
  let prior = deadline.val
  guard prior == 0L || start + RequestBudget.to_int64() < prior else {
    fail("Lease renewal window lost")
  }
  let stamp = @core.rfc3339(@env.now().reinterpret_as_int64() / 1000L).replace_all(
    old="Z",
    new=".000000Z",
  )
  let candidate = lease.with_field("spec", next_spec(lease, id, stamp))
  let saved = @async.with_timeout(RequestBudget, () => {
    api.update(lease_type, candidate)
  })
  let finished = @async.now()
  guard !saved.resource_version().is_empty() &&
    saved.resource_version() != lease.resource_version() &&
    !saved.deleting() &&
    @core.field(saved.metadata(), "uid") == @core.field(lease.metadata(), "uid") &&
    @core.field(@core.field(saved.json(), "spec"), "holderIdentity") ==
    Json::string(id) &&
    @core.field(@core.field(saved.json(), "spec"), "leaseDurationSeconds") ==
    Json::number(15.0) &&
    finished < start + RequestBudget.to_int64() &&
    (prior == 0L || finished < prior) else {
    fail("Lease update not confirmed")
  }
  deadline.val = start + LeaseWindow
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
    @async.sleep(renewal_delay(deadline.val, @async.now()))
    current = claim(api, current, id, deadline)
  }
}
