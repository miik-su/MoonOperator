///|
async fn main {
  guard @async.platform is Linux else {
    fail(
      "TLS acceptance probe requires Linux/OpenSSL; unavailable is not a pass",
    )
  }
  @async.with_timeout(20000, () => {
    @fs.mkdir("_build/tls-fixtures", recursive=true, allow_exist=true)
    for name in ["localhost", "unrelated"] {
      let output = @shell.Cmd(
        "openssl",
        [
          "req",
          "-x509",
          "-newkey",
          "rsa:2048",
          "-nodes",
          "-keyout",
          "_build/tls-fixtures/" + name + ".key",
          "-out",
          "_build/tls-fixtures/" + name + ".crt",
          "-days",
          "1",
          "-subj",
          "/CN=" + name,
          "-addext",
          "subjectAltName=DNS:" + name,
        ],
        stdout=Discard,
        stderr=Discard,
      ).output(timeout_ms=10000)
      output.check()
    }
    @fs.mkdir("_build/tls-fixtures/public", allow_exist=true)
    @fs.write_file(
      "_build/tls-fixtures/public/probe.json", "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}",
    )
    let reservation = @socket.TcpServer(@socket.Addr::parse("127.0.0.1:0"))
    let port = reservation.addr.port()
    reservation.close()
    @async.with_task_group(group => {
      group.spawn_bg(() => {
        @shell.Cmd(
          "openssl",
          [
            "s_server",
            "-accept",
            "127.0.0.1:\{port}",
            "-cert",
            "../localhost.crt",
            "-key",
            "../localhost.key",
            "-HTTP",
            "-quiet",
          ],
          cwd="_build/tls-fixtures/public",
          stdout=Discard,
          stderr=Discard,
        ).run(timeout_ms=15000)
      })
      let request : @client.Request = {
        verb: "GET",
        path: "/probe.json",
        body: Json::null(),
        content_type: "application/json",
      }
      let positive = @transport.Config::new(
        "https://localhost:\{port}",
        ca_file="_build/tls-fixtures/localhost.crt",
        timeout_ms=3000,
      )
      for attempt in 0..<30 {
        let reply = positive.send(request) catch {
          error => {
            if attempt == 29 {
              raise error
            }
            @async.sleep(100)
            continue
          }
        }
        assert_eq(reply.code, 200)
        assert_eq(reply.body, {})
        break
      }
      let wrong_ca = @transport.Config::new(
        "https://localhost:\{port}",
        ca_file="_build/tls-fixtures/unrelated.crt",
        timeout_ms=3000,
      )
      assert_true(
        try wrong_ca.send(request) catch {
          @tls.TlsError(_) => true
          _ => false
        } noraise {
          _ => false
        },
      )
      let wrong_host = @transport.Config::new(
        "https://127.0.0.1:\{port}",
        ca_file="_build/tls-fixtures/localhost.crt",
        timeout_ms=3000,
      )
      assert_true(
        try wrong_host.send(request) catch {
          @tls.TlsError(_) => true
          _ => false
        } noraise {
          _ => false
        },
      )
      group.return_immediately(())
    })
    let report : Json = {
      "platform": "Linux",
      "positive_trusted_ca_hostname": true,
      "unrelated_ca_rejected": true,
      "wrong_hostname_rejected": true,
      "fixtures": "ephemeral self-signed certificates generated under ignored _build directory; no private keys distributed",
    }
    @fs.write_file("tls-negative-report.json", report.stringify(indent=2))
    println(report.stringify())
  })
}
