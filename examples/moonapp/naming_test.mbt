///|
fn named_app(name : String, ns : String) -> @core.Resource raise {
  @core.Resource::from_json({
    "apiVersion": "moonoperator.dev/v1",
    "kind": "MoonApp",
    "metadata": { "name": name, "namespace": ns, "uid": "app-uid" },
    "spec": { "image": "nginx:1.27" },
  })
}

///|
test "MoonApp child names and selectors follow Kubernetes limits" {
  let cases = [
    "demo-app",
    "demo.app",
    "demo.app.prod",
    "9demo",
    "a".repeat(63),
    "a".repeat(64),
    "a".repeat(253),
  ]
  for name in cases {
    let app = named_app(name, "demo")
    let children = @moonapp.desired(app)
    let deployment = children[0].1
    let service = children[1].1
    assert_eq(deployment.key().name, name)
    let service_name = service.key().name
    assert_true(service_name.length() <= 63)
    let first = service_name.get_char(0).unwrap()
    assert_true(first >= 'a' && first <= 'z')
    assert_true(
      service_name.all(c => {
        (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-'
      }),
    )
    if name == "demo-app" || name.length() == 63 {
      assert_eq(service_name, name)
    }
    let dep_spec = @core.field(deployment.json(), "spec")
    let labels = @core.field(
      @core.field(@core.field(dep_spec, "template"), "metadata"),
      "labels",
    )
    assert_eq(
      labels,
      @core.field(@core.field(dep_spec, "selector"), "matchLabels"),
    )
    assert_eq(
      labels,
      @core.field(@core.field(service.json(), "spec"), "selector"),
    )
    let instance = @core.text(@core.field(labels, "app.kubernetes.io/instance"))
    if name.length() <= 63 {
      assert_eq(instance, name)
    } else {
      assert_eq(instance, service_name)
    }
    assert_eq(@moonapp.desired(app)[1].1.key().name, service_name)
  }
  assert_true(
    @moonapp.desired(named_app("demo.app", "demo"))[1].1.key().name !=
    @moonapp.desired(named_app("demo-app", "demo"))[1].1.key().name,
  )
  assert_true(
    @moonapp.desired(named_app("demo.app", "demo"))[1].1.key().name !=
    @moonapp.desired(named_app("demo.app", "other"))[1].1.key().name,
  )
  assert_true(
    @moonapp.desired(named_app("a".repeat(63) + "b", "demo"))[1].1.key().name !=
    @moonapp.desired(named_app("a".repeat(63) + "c", "demo"))[1].1.key().name,
  )
  for name in ["Invalid", "a..b", "a-", "a_b", "a".repeat(254)] {
    assert_true(
      try @moonapp.desired(named_app(name, "demo")) catch {
        @core.Invalid(_) => true
        _ => false
      } noraise {
        _ => false
      },
    )
  }
}

///|
async test "MoonApp preflights the derived Service and publishes its actual name" {
  let fake = @testing.Fake::new()
  let client = fake.client()
  let app = client.create(@moonapp.app_type, named_app("demo.app", "demo"))
  let expected = @moonapp.desired(app)[1].1
  let name = expected.key().name
  let foreign = client.create(
    @moonapp.service_type,
    expected.with_metadata("ownerReferences", [
      { "uid": "foreign", "controller": true },
    ]),
  )
  let writes = fake.write_count()
  assert_true(
    try @moonapp.reconcile(client, app.key(), adopt_unowned=true) catch {
      @core.Invalid(_) => true
      _ => false
    } noraise {
      _ => false
    },
  )
  assert_eq(fake.write_count(), writes + 1)
  assert_eq(
    client.get(@moonapp.service_type, "demo", name).json(),
    foreign.json(),
  )
  assert_true(
    try client.get(@moonapp.deployment_type, "demo", "demo.app") catch {
      @core.Api(404, _) => true
      _ => false
    } noraise {
      _ => false
    },
  )
  ignore(client.delete(@moonapp.service_type, "demo", name))
  ignore(@moonapp.reconcile(client, app.key()))
  let status = @core.field(
    client.get(@moonapp.app_type, "demo", "demo.app").json(),
    "status",
  )
  assert_eq(@core.field(status, "serviceName"), Json::string(name))
  let writes = fake.write_count()
  ignore(@moonapp.reconcile(client, app.key()))
  assert_eq(fake.write_count(), writes)
}

///|
async test "MoonApp keeps the selector and identity of a legacy dotted Deployment" {
  let fake = @testing.Fake::new()
  let client = fake.client()
  let app = client.create(@moonapp.app_type, named_app("demo.app", "demo"))
  let expected = @moonapp.desired(app)[0].1
  let selector : Json = {
    "matchLabels": {
      "app.kubernetes.io/instance": "demo.app",
      "app.kubernetes.io/managed-by": "moonoperator",
    },
  }
  let original = client.create(@moonapp.deployment_type, expected)
  assert_eq(
    @core.field(@core.field(original.json(), "spec"), "selector"),
    selector,
  )
  ignore(@moonapp.reconcile(client, app.key()))
  let updated = client.get(@moonapp.deployment_type, "demo", "demo.app")
  assert_eq(
    @core.field(updated.metadata(), "uid"),
    @core.field(original.metadata(), "uid"),
  )
  assert_eq(
    @core.field(@core.field(updated.json(), "spec"), "selector"),
    selector,
  )
}
