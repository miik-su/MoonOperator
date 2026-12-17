///|
test "transport rejects invalid explicit ports before connecting" {
  for
    port in [
      "", "0", "00000", "65536", "9999999999", "+1", "-1", "x", "44.3", "443/", "443:80",
      " 80", "８０",
    ] {
    assert_true(
      try @transport.Config::in_cluster("::1", port~) catch {
        @core.Invalid(_) => true
        error => raise error
      } noraise {
        _ => false
      },
    )
    if port != "443/" {
      for host in ["api.example", "[::1]"] {
        assert_true(
          try @transport.Config::new("https://" + host + ":" + port) catch {
            @core.Invalid(_) => true
            error => raise error
          } noraise {
            _ => false
          },
        )
      }
    }
  }
  for
    origin in [
      "https://api.example", "https://[::1]", "https://api.example:1", "https://[::1]:65535",
      "https://api.example:443/",
    ] {
    ignore(@transport.Config::new(origin))
  }
  ignore(@transport.Config::in_cluster("::1", port="6443"))
  ignore(@transport.Config::in_cluster("[::1]"))
}
