///|
test "resource identity uses the full GVK, namespace and name" {
  let gvk : @core.GVK = { group: "demo.dev", version: "v1", kind: "App", }
  let key : @core.Key = { gvk, ns: "alpha", name: "demo", }
  let table : Map[@core.Key, Int32] = Map([])
  table[key] = 1
  assert_eq(
    table.get({
      gvk: { group: "demo.dev", version: "v1", kind: "App", },
      ns: "alpha",
      name: "demo",
    }),
    Some(1),
  )
  for
    different in [
      { ..key, ns: "beta", },
      { ..key, name: "other", },
      { ..key, gvk: { ..gvk, group: "other.dev", }, },
      { ..key, gvk: { ..gvk, version: "v2", }, },
      { ..key, gvk: { ..gvk, kind: "Other", }, },
    ] {
    assert_false(key == different)
    assert_eq(table.get(different), None)
  }
  let kind : @core.ResourceType = { gvk, plural: "apps", scope: Namespaced, }
  assert_false(kind == { ..kind, scope: Cluster, })
  assert_false(kind == { ..kind, plural: "other", })
}

///|
test "operator errors retain classification without debugging arbitrary details" {
  let rendered = @debug.to_string(@core.Api(403, "fixture-private-value"))
  assert_true(rendered.contains("403"))
  assert_false(rendered.contains("fixture-private-value"))
}
