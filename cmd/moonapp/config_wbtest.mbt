///|
test "disconnect threshold accepts only bounded numeric scalars" {
  assert_eq(disconnect_threshold("0"), 0)
  assert_eq(disconnect_threshold("3600000"), 3600000)
  for
    raw in [
      "[".repeat(256) + "1" + "]".repeat(256),
      "{}",
      "false",
      "-1",
      "1.5",
      "3600001",
    ] {
    assert_true(
      try disconnect_threshold(raw) catch {
        @core.Invalid(_) => true
        _ => false
      } noraise {
        _ => false
      },
    )
  }
}
