///|
test "only clean EOF near the watch timeout qualifies for immediate renewal" {
  assert_false(normal_renewal(None, 60000L))
  assert_false(normal_renewal(Some(1000L), 55999L))
  assert_true(normal_renewal(Some(1000L), 56000L))
  assert_true(normal_renewal(Some(1000L), 61000L))
}

///|
async test "idle renewals preserve the last RV and only premature EOF emits a warning" {
  let metrics = @observability.Metrics::new()
  let logs : Array[Json] = []
  let logger = @observability.Logger::new(record => logs.push(record))
  let versions : Array[String] = []
  let lists = Ref(0)
  let source : Sessions = {
    list: () => {
      lists.val += 1
      { items: [], resource_version: "list", continue_token: "", }
    },
    watch: (rv, emit, opened) => {
      versions.push(rv)
      match versions.length() {
        1 => {
          opened(@async.now() - 60000L)
          emit(Bookmark("next"))
        }
        2 | 3 => opened(@async.now() - 60000L)
        4 => opened(@async.now())
        _ => raise @core.Api(403, "stop")
      }
    },
  }
  let kind : @core.ResourceType = {
    gvk: { group: "", version: "v1", kind: "Pod", },
    plural: "pods",
    scope: Namespaced,
  }
  source.run(
    kind,
    @cache.Store::new(),
    @queue.Queue::new(),
    ns="",
    metrics~,
    logger~,
    predicate=@watch.changed,
    progress=@observability.Progress::new(),
  ) catch {
    @core.Api(403, _) => ()
    error => raise error
  }
  assert_eq(lists.val, 1)
  assert_eq(versions, ["list", "next", "next", "next", "next"])
  assert_eq(metrics.count("watch_reconnect"), 1L)
  assert_eq(
    logs
    .filter(record => {
      @core.field(record, "event") == Json::string("watch_reconnect")
    })
    .length(),
    1,
  )
}
