///|
fn check_app(obj : Json) -> Unit raise {
  guard @core.field(obj, "kind") is String("MoonApp") &&
    @core.field(obj, "apiVersion") is String("moonoperator.dev/v1") else {
    fail("expected a v1 MoonApp")
  }
  let spec = @crd.validate(@app.spec_schema(), @core.field(obj, "spec"))
  guard @core.field(spec, "image") is String(image) && !image.trim().is_empty() else {
    fail("invalid image")
  }
}

///|
fn convert_apps(req : Json) -> Json raise {
  let target = @core.field(req, "desiredAPIVersion")
  guard target is String("moonoperator.dev/v1" | "moonoperator.dev/v1alpha1") &&
    @core.field(req, "objects") is Array(objects) &&
    !objects.is_empty() else {
    fail("unsupported conversion")
  }
  let converted : Array[Json] = []
  for obj in objects {
    guard obj is Object(fields) &&
      @core.field(obj, "kind") is String("MoonApp") &&
      @core.field(obj, "apiVersion")
      is String("moonoperator.dev/v1" | "moonoperator.dev/v1alpha1") else {
      fail("unsupported MoonApp")
    }
    let copy = fields.copy()
    copy["apiVersion"] = target
    converted.push(Json::object(copy))
  }
  Json::array(converted)
}

///|
fn review(path : String, input : Json) -> Json raise {
  let req = @core.field(input, "request")
  guard @core.field(req, "uid") is String(uid) &&
    !uid.is_empty() &&
    uid.length() <= 128 else {
    fail("missing request UID")
  }
  let kind = @core.field(input, "kind")
  let version = @core.field(input, "apiVersion")
  let response : Json = match (path, kind, version) {
    ("/validate", String("AdmissionReview"), String("admission.k8s.io/v1")) => {
      let resource = @core.field(req, "resource")
      let allowed = @core.field(resource, "group") is String("moonoperator.dev") &&
        @core.field(resource, "version") is String("v1") &&
        @core.field(resource, "resource") is String("moonapps") &&
        @core.field(req, "subResource") is (Null | String("")) &&
        @core.field(req, "operation") is String("CREATE" | "UPDATE") &&
        (try check_app(@core.field(req, "object")) catch {
          _ => false
        } noraise {
          _ => true
        })
      if allowed {
        { "uid": uid, "allowed": true }
      } else {
        {
          "uid": uid,
          "allowed": false,
          "status": {
            "code": 422,
            "message": "expected a valid MoonApp v1 create or update",
          },
        }
      }
    }
    ("/convert", String("ConversionReview"), String("apiextensions.k8s.io/v1")) =>
      try convert_apps(req) catch {
        _ =>
          {
            "uid": uid,
            "result": {
              "status": "Failure",
              "message": "unsupported MoonApp conversion",
            },
          }
      } noraise {
        objects =>
          {
            "uid": uid,
            "result": { "status": "Success" },
            "convertedObjects": objects,
          }
      }
    _ => fail("unknown review")
  }
  { "kind": kind, "apiVersion": version, "response": response }
}

///|
async fn handle_review(conn : @http.ServerConnection) -> Unit {
  let req = conn.read_request()
  // Kubernetes appends a timeout query to the configured webhook path.
  let path = match req.path.split_once("?") {
    Some((route, _)) => route.to_owned()
    None => req.path
  }
  guard path is ("/validate" | "/convert") else {
    conn.send_response(404, "Not Found")
    conn.end_response()
    return
  }
  guard req.meth == Post else {
    conn.send_response(405, "Method Not Allowed", extra_headers={
      "Allow": "POST",
      "Connection": "close",
    })
    conn.end_response()
    return
  }
  let bytes = Buffer()
  while conn.read_some(max_len=8192) is Some(chunk) {
    if bytes.length() + chunk.length() > 4194304 {
      conn.send_response(413, "Content Too Large")
      conn.end_response()
      return
    }
    bytes.write_bytesview(chunk)
  }
  let body = try {
    let input = @strictjson.parse(@utf8.decode(bytes.to_bytes()))
    ignore(@core.json_size(input, max_bytes=4194304))
    review(path, input).stringify()
  } catch {
    _ => {
      conn.send_response(400, "Bad Request")
      conn.end_response()
      return
    }
  }
  conn.send_response(200, "OK", extra_headers={
    "Content-Type": "application/json",
    "Connection": "close",
  })
  conn.write(body)
  conn.end_response()
}

///|
/// Only the local TLS proxy may forward reviews to this process.
async fn serve_reviews(server : @http.Server) -> Unit {
  defer server.close()
  let active = Ref(0)
  @async.with_task_group(group => {
    for ;; {
      while active.val >= 4 {
        @async.sleep(5)
      }
      let (conn, _) = server.accept()
      active.val += 1
      group.spawn_bg(() => {
        defer conn.close()
        defer {
          active.val -= 1
        }
        @async.with_timeout(3000, () => handle_review(conn)) catch {
          err => if @async.is_being_cancelled() { raise err }
        }
      })
    }
  })
}
