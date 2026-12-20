///|
fn admission(image : String) -> Json {
  {
    "apiVersion": "admission.k8s.io/v1",
    "kind": "AdmissionReview",
    "request": {
      "uid": "req-1",
      "operation": "CREATE",
      "resource": {
        "group": "moonoperator.dev",
        "version": "v1",
        "resource": "moonapps",
      },
      "object": {
        "apiVersion": "moonoperator.dev/v1",
        "kind": "MoonApp",
        "spec": { "image": image },
      },
    },
  }
}

///|
test "admission echoes UID and denies invalid images without disclosing values" {
  for image in ["nginx", "   ", ""] {
    let result = @core.field(review("/validate", admission(image)), "response")
    assert_eq(@core.field(result, "uid"), Json::string("req-1"))
    assert_eq(@core.field(result, "allowed"), Json::boolean(image == "nginx"))
  }
}

///|
test "conversion preserves order, metadata, spec and status and rejects mixed kinds" {
  let first : Json = {
    "apiVersion": "moonoperator.dev/v1",
    "kind": "MoonApp",
    "metadata": { "name": "first", "resourceVersion": "2" },
    "spec": { "image": "demo" },
    "status": { "custom": true },
  }
  let second : Json = {
    "apiVersion": "moonoperator.dev/v1",
    "kind": "MoonApp",
    "metadata": { "name": "second" },
  }
  let objects = convert_apps({
    "desiredAPIVersion": "moonoperator.dev/v1alpha1",
    "objects": [first, second],
  })
  assert_eq(
    convert_apps({
      "desiredAPIVersion": "moonoperator.dev/v1",
      "objects": objects,
    }),
    Json::array([first, second]),
  )
  let resp = @core.field(
    review("/convert", {
      "kind": "ConversionReview",
      "apiVersion": "apiextensions.k8s.io/v1",
      "request": {
        "uid": "r",
        "desiredAPIVersion": "moonoperator.dev/v1",
        "objects": [first, { "kind": "Secret" }],
      },
    }),
    "response",
  )
  assert_eq(@core.field(resp, "uid"), Json::string("r"))
  assert_eq(
    @core.field(@core.field(resp, "result"), "status"),
    Json::string("Failure"),
  )
  assert_eq(@core.field(resp, "convertedObjects"), Json::null())
}

///|
async test "webhook loopback rejects duplicate JSON keys then serves a valid review" {
  let server = @http.Server(@socket.Addr::parse("127.0.0.1:0"))
  let url = "http://127.0.0.1:\{server.addr.port()}/validate"
  @async.with_task_group(group => {
    group.spawn_bg(() => serve_reviews(server), no_wait=true)
    for route in ["/validate?timeout=5s", "/convert", "/other"] {
      let (response, _) = @http.get(
        "http://127.0.0.1:\{server.addr.port()}\{route}",
      )
      if route == "/other" {
        assert_eq(response.code, 404)
      } else {
        assert_eq(response.code, 405)
        assert_eq(response.headers.get("Allow"), Some("POST"))
      }
    }
    let (bad, _) = @http.post(url, "{\"request\":{},\"request\":{}}")
    assert_eq(bad.code, 400)
    let (ok, data) = @http.post(
      url + "?timeout=5s",
      admission("demo").stringify(),
    )
    assert_eq(ok.code, 200)
    let resp = @core.field(@strictjson.parse(data.text()), "response")
    assert_eq(@core.field(resp, "allowed"), Json::boolean(true))
  })
}
