///|
test "guest output rejects nested JSON before decoding" {
  assert_eq(decode_result("0"), 0)
  assert_eq(decode_result("1"), 1)
  for
    output in [
      "[".repeat(512) + "1" + "]".repeat(512),
      "{}",
      "true",
      "2",
      "0.5",
    ] {
    assert_true(
      try decode_result(output) catch {
        InvalidResult => true
        _ => false
      } noraise {
        _ => false
      },
    )
  }
}
