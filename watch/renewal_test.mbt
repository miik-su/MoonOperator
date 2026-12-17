///|
test "healthy renewal clears failure delay without advancing resourceVersion" {
  let state = @watch.State::new()
  state.listed("opaque")
  assert_eq(state.disconnected(500, 0), 100)
  assert_eq(state.disconnected(500, 0), 200)
  state.reset_backoff()
  assert_eq(state.version(), "opaque")
  assert_false(state.needs_list())
  assert_eq(state.disconnected(0, 0), 100)
}

///|
test "oversized JSON nesting is invalid watch input" {
  let parser = @watch.Parser::new()
  let data = "[".repeat(129) + "]".repeat(129) + "\n"
  assert_true(
    try parser.feed(@utf8.encode(data)) catch {
      @core.Invalid(_) => true
      error => raise error
    } noraise {
      _ => false
    },
  )
}
