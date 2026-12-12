///|
/// Freeze the first credential in a Pod-local memory volume. Never log tokens.
async fn expiry_probe(kind : @core.ResourceType, ns : String) -> Json {
  let projected = "/expiry/token"
  let frozen = "/probe-memory/token"
  let old = @fs.read_file(projected).text()
  assert_false(old.is_empty())
  @fs.write_file(frozen, old)
  let client = @transport.Config::new(
    "https://kubernetes.default.svc",
    token_file=frozen,
    ca_file="/var/run/secrets/kubernetes.io/serviceaccount/ca.crt",
  ).client()
  let started = @async.now()
  let first = client.get(kind, ns, "client-probe-a")
  @async.sleep(600000)
  while true {
    let denied = try client.get(kind, ns, "client-probe-a") catch {
      @core.Api(401, _) => true
      error => raise error
    } noraise {
      _ => false
    }
    if denied {
      break
    }
    guard @async.now() - started < 780000L else {
      fail("old projected token still accepted")
    }
    @async.sleep(5000)
  }
  let elapsed = @async.now() - started
  let fresh = @fs.read_file(projected).text()
  assert_true(!fresh.is_empty() && fresh != old)
  @fs.write_file(frozen, fresh)
  let recovered = client.get(kind, ns, "client-probe-a")
  assert_eq(recovered.key(), first.key())
  assert_eq(recovered.resource_version(), first.resource_version())
  return {
    "expiration_seconds": 600,
    "denial_elapsed_ms": elapsed.to_string(),
    "expired_status": 401,
    "projection_changed": true,
    "same_client_recovered": true,
    "same_resource_version": true,
  }
}
