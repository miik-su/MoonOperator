///|
test "YAML kubeconfig supports context and rejects ambiguous duplicate secrets" {
  let input =
    #|apiVersion: v1
    #|kind: Config
    #|current-context: demo
    #|contexts:
    #|  - name: demo
    #|    context:
    #|      cluster: c
    #|      user: u
    #|clusters:
    #|  - name: c
    #|    cluster:
    #|      server: https://api.example
    #|users:
    #|  - name: u
    #|    user:
    #|      token: test-token
  ignore(@transport.Config::parse_kubeconfig(input))
  let quoted = input.replace_all(old="test-token", new="'123'")
  ignore(
    @transport.Config::parse_kubeconfig(
      quoted + "\nextra: [true, null, {a: 42}]",
    ),
  )
  let nested = input + "\nextra: " + "[".repeat(63) + "0" + "]".repeat(63)
  ignore(@transport.Config::parse_kubeconfig(nested))
  for
    invalid in [
      input + "\n---\n" + input,
      input + "\nextra: {a: 1, 'a': 2}",
      input + "\nextra: {true: 1}",
      input + "\nextra: {[a]: 1}",
      input + "\nextra: &ref value\nother: *ref",
      input + "\nextra: !!str value",
      input + "\nextra: " + "[".repeat(64) + "0" + "]".repeat(64),
      input.replace_all(old="test-token", new="0xff"),
      input.replace_all(old="test-token", new="0o12"),
      input.replace_all(old="test-token", new="1.5"),
      input.replace_all(old="test-token", new="false"),
      input.replace_all(old="test-token", new=".nan"),
      input.replace_all(old="token: test-token", new="token: 123"),
      input + "\n  - name: u\n    user: {}\n",
      input.replace_all(
        old="token: test-token",
        new="token: test-token\n      tokenFile: /tmp/token",
      ),
      input.replace_all(
        old="server: https://api.example",
        new="server: https://api.example\n      insecure-skip-tls-verify: nope",
      ),
      input.replace_all(old="token: test-token", new="client-key: /tmp/key"),
    ] {
    assert_true(
      try @transport.Config::parse_kubeconfig(invalid) catch {
        @core.Invalid(_) => true
        _ => false
      } noraise {
        _ => false
      },
    )
  }
  let duplicate = input + "\ncurrent-context: other\n"
  assert_true(
    try @transport.Config::parse_kubeconfig(duplicate) catch {
      @core.Invalid(_) => true
      _ => false
    } noraise {
      _ => false
    },
  )
  assert_true(
    try @transport.Config::parse_kubeconfig("x: &a [1,2]\ny: *a") catch {
      @core.Invalid(_) => true
      _ => false
    } noraise {
      _ => false
    },
  )
}
