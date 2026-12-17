///|
async test "excessive resource nesting is terminal without retry" {
  let metrics = @observability.Metrics::new()
  let queue = @queue.Queue::new()
  queue.add({
    gvk: { group: "", version: "v1", kind: "Pod", },
    ns: "demo",
    name: "x",
  })
  let controller = @controller.Controller::new(
    queue,
    _ => {
      let nested = "[".repeat(128) + "]".repeat(128)
      ignore(
        @core.Resource::parse(
          "{\"apiVersion\":\"v1\",\"kind\":\"Pod\",\"metadata\":{\"name\":\"x\"},\"spec\":" +
          nested +
          "}",
        ),
      )
      Complete
    },
    metrics~,
  )
  assert_true(controller.step(0L))
  assert_eq(metrics.count("reconcile_invalid"), 1L)
  assert_eq(metrics.count("queue_retry"), 0L)
  assert_eq(queue.pending(), 0)
}
