///|
async fn main {
  let args = @env.args()
  if args.length() == 2 && args[1] == "hold" {
    @async.sleep(900000)
    return
  }
  guard (args.length() == 3 && ["allow", "deny"].contains(args[2])) ||
    (args.length() == 4 && args[2] == "body") else {
    fail("usage: diagnostic_probe URL allow|deny|body [EXPECTED_BODY_TEXT]")
  }
  let result = @async.with_timeout_opt(1500, () => @http.get(args[1]))
  match (args[2], result) {
    ("allow", Some((response, body))) => {
      assert_eq(response.code, 200)
      assert_true(body.text().contains("moonoperator_queue_depth"))
    }
    ("body", Some((response, body))) => {
      assert_eq(response.code, 200)
      assert_true(body.text().contains(args[3]))
      println("Service HTTP 200 and expected body verified")
      return
    }
    ("deny", None) => ()
    ("deny", Some((response, _))) =>
      fail("diagnostic access returned HTTP \{response.code} while denied")
    _ => fail("diagnostic access did not match expected policy")
  }
  println("diagnostic policy " + args[2] + " verified")
}
