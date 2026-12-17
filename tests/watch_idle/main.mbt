///|
async fn main {
  let server = @http.Server(@socket.Addr::parse("127.0.0.1:0"))
  defer server.close()
  let config = @transport.Config::new(
    "http://127.0.0.1:\{server.addr.port()}",
    allow_loopback_http=true,
  )
  let kind : @core.ResourceType = {
    gvk: { group: "", version: "v1", kind: "Pod", },
    plural: "pods",
    scope: Namespaced,
  }
  let metrics = @observability.Metrics::new()
  let logs : Array[Json] = []
  let logger = @observability.Logger::new(entry => logs.push(entry))
  @async.with_timeout(75000, () => {
    @async.with_task_group(group => {
      group.spawn_bg(() => {
        @runtime.inform(
          config,
          kind,
          "demo",
          @cache.Store::new(),
          @queue.Queue::new(),
          metrics~,
          logger~,
        )
      })
      let mut started = 0L
      let mut ended = 0L
      for index in 0..<3 {
        let (conn, _) = server.accept()
        defer conn.close()
        let request = conn.read_request()
        conn.skip_request_body()
        if index == 0 {
          assert_false(request.path.contains("watch=true"))
          conn.send_response(200, "OK")
          conn.write(
            "{\"metadata\":{\"resourceVersion\":\"idle-rv\"},\"items\":[]}",
          )
          conn.end_response()
          continue
        }
        assert_true(request.path.contains("watch=true"))
        assert_true(request.path.contains("timeoutSeconds=60"))
        assert_true(request.path.contains("resourceVersion=idle-rv"))
        if index == 1 {
          conn.send_response(200, "OK")
          conn.write("\n")
          conn.flush()
          started = @async.now()
          @async.sleep(60000)
          ended = @async.now()
          conn.end_response()
        } else {
          let gap = @async.now() - ended
          assert_eq(metrics.count("watch_relist"), 1L)
          assert_eq(metrics.count("watch_reconnect"), 0L)
          assert_false(
            logs.any(entry => {
              @core.field(entry, "event") == Json::string("watch_reconnect")
            }),
          )
          let report : Json = {
            "idle_ms": ended - started,
            "renewal_gap_ms": gap,
            "rv_preserved": true,
            "list_count": 1,
            "watch_requests": 2,
            "fault_reconnects": 0,
            "reconnect_warnings": 0,
          }
          println(report.stringify())
        }
      }
      group.return_immediately(())
    })
  })
}
