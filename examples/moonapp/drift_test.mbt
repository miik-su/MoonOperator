///|
async test "Service owns the exact selector and TCP port while retaining allocations" {
  let fake = @testing.Fake::new()
  let client = fake.client()
  let app = client.create(@moonapp.app_type, named_app("demo", "demo"))
  ignore(@moonapp.reconcile(client, app.key()))
  let kind = @moonapp.service_type
  let expected = @core.field(client.get(kind, "demo", "demo").json(), "spec")
  let changes : Array[Json] = [
    { "selector": { "track": "canary" } },
    { "selector": { "app.kubernetes.io/instance": "wrong" } },
    { "ports": [{ "port": 80, "targetPort": 80, "protocol": "UDP" }] },
    { "ports": [{ "port": 81, "targetPort": 80, "protocol": "TCP" }] },
  ]
  ignore(
    client.patch(kind, "demo", "demo", { "spec": { "clusterIP": "10.0.0.1" } }),
  )
  for change in changes {
    ignore(client.patch(kind, "demo", "demo", { "spec": change }))
    let before = fake.write_count()
    ignore(@moonapp.reconcile(client, app.key()))
    assert_eq(fake.write_count(), before + 1)
    let spec = @core.field(client.get(kind, "demo", "demo").json(), "spec")
    assert_eq(@core.field(spec, "selector"), @core.field(expected, "selector"))
    assert_eq(@core.field(spec, "ports"), [
      { "port": 80, "targetPort": 80, "protocol": "TCP" },
    ])
    assert_eq(@core.field(spec, "clusterIP"), "10.0.0.1")
    for _ in 0..<5 {
      ignore(@moonapp.reconcile(client, app.key()))
    }
    assert_eq(fake.write_count(), before + 1)
  }
}

///|
async test "scale preserves sidecar order and app environment" {
  let fake = @testing.Fake::new()
  let client = fake.client()
  let app = client.create(@moonapp.app_type, named_app("demo", "demo"))
  ignore(@moonapp.reconcile(client, app.key()))
  let kind = @moonapp.deployment_type
  let dep = client.get(kind, "demo", "demo")
  let spec = @core.field(dep.json(), "spec")
  let pod = @core.field(@core.field(spec, "template"), "spec")
  guard @core.field(pod, "containers") is Array(containers) &&
    containers[0] is Object(fields) else {
    fail("missing app")
  }
  fields["env"] = [{ "name": "LOG_LEVEL", "value": "debug" }]
  containers.insert(0, { "name": "sidecar", "image": "other" })
  ignore(client.update(kind, dep.with_field("spec", spec)))
  for count in [1, 2] {
    ignore(
      client.patch(@moonapp.app_type, "demo", "demo", {
        "spec": { "replicas": count },
      }),
    )
    let before = fake.write_count()
    for _ in 0..<5 {
      ignore(@moonapp.reconcile(client, app.key()))
    }
    assert_eq(fake.write_count(), before + count - 1)
    let updated = @core.field(client.get(kind, "demo", "demo").json(), "spec")
    assert_eq(
      @core.field(
        @core.field(@core.field(updated, "template"), "spec"),
        "containers",
      ),
      Json::array(containers),
    )
  }
}

///|
async test "CLI conflict policy retries without adopting an unowned Service" {
  let fake = @testing.Fake::new()
  let client = fake.client()
  let app = client.create(@moonapp.app_type, named_app("demo", "demo"))
  let kind = @moonapp.service_type
  let blocker = client.create(
    kind,
    @core.Resource::from_json({
      "apiVersion": "v1",
      "kind": "Service",
      "metadata": { "name": "demo", "namespace": "demo" },
    }),
  )
  assert_true(
    @moonapp.reconcile(client, app.key(), retry_ownership_conflicts=true)
    is RequeueAfter(30000),
  )
  assert_eq(client.get(kind, "demo", "demo").json(), blocker.json())
  client.delete(kind, "demo", "demo")
  ignore(@moonapp.reconcile(client, app.key(), retry_ownership_conflicts=true))
  assert_true(
    @core.field(client.get(kind, "demo", "demo").metadata(), "ownerReferences")
    is Array([_]),
  )
}
