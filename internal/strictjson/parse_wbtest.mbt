///|
test "depth counts containers only and rejects the first excess level" {
  for limit in [64, 128] {
    let payload = Json::string("\\\"[[[{{{}}}]]]").stringify()
    let nested = "[".repeat(limit) + payload + "]".repeat(limit)
    ignore(parse(nested, max_depth=limit))
    assert_true(
      try parse("{\"x\":" + nested + "}", max_depth=limit) catch {
        DepthExceeded => true
        error => raise error
      } noraise {
        _ => false
      },
    )
  }
}

///|
test "duplicate keys and malformed input still fail" {
  for invalid in ["{\"k\":1,\"k\":2}", "][", "[\"unterminated"] {
    assert_true(
      try parse(invalid) catch {
        _ => true
      } noraise {
        _ => false
      },
    )
  }
}
