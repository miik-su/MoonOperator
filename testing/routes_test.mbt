///|
async test "Fake separates status object names, status writes and all-namespace lists" {
  let client = @testing.Fake::new().client()
  let kind : @core.ResourceType = {
    gvk: { group: "demo.dev", version: "v1", kind: "App", },
    plural: "apps",
    scope: Namespaced,
  }
  for (ns, name) in [("alpha", "status"), ("beta", "status"), ("beta", "b")] {
    ignore(
      client.create(
        kind,
        @core.Resource::from_json({
          "apiVersion": "demo.dev/v1",
          "kind": "App",
          "metadata": { "namespace": ns, "name": name },
          "spec": { "keep": true },
        }),
      ),
    )
  }
  for (ns, count) in [("alpha", 1), ("beta", 2), ("", 3)] {
    assert_eq(client.list(kind, ns).items.length(), count)
  }
  ignore(
    client.patch(
      kind,
      "alpha",
      "status",
      { "spec": { "keep": false }, "status": { "ok": true } },
      status=true,
    ),
  )
  let obj = client.get(kind, "alpha", "status").json()
  assert_eq(@core.field(obj, "status"), { "ok": true })
  assert_eq(@core.field(obj, "spec"), { "keep": true })
  client.delete(kind, "alpha", "status")
  assert_eq(client.list(kind, "").items.length(), 2)
}
