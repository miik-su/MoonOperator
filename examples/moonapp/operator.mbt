///|
pub let app_type : @core.ResourceType = {
  gvk: { group: "moonoperator.dev", version: "v1", kind: "MoonApp", },
  plural: "moonapps",
  scope: Namespaced,
}

///|
pub let deployment_type : @core.ResourceType = {
  gvk: { group: "apps", version: "v1", kind: "Deployment", },
  plural: "deployments",
  scope: Namespaced,
}

///|
pub let service_type : @core.ResourceType = {
  gvk: { group: "", version: "v1", kind: "Service", },
  plural: "services",
  scope: Namespaced,
}

///|
pub fn spec_schema() -> Json {
  {
    "type": "object",
    "required": ["image"],
    "properties": {
      "image": { "type": "string", "minLength": 1 },
      "replicas": {
        "type": "integer",
        "default": 1,
        "minimum": 0,
        "maximum": 1000,
      },
      "port": {
        "type": "integer",
        "default": 80,
        "minimum": 1,
        "maximum": 65535,
      },
    },
  }
}

///|
pub fn desired(
  app : @core.Resource,
) -> Array[(@core.ResourceType, @core.Resource)] raise {
  let spec = @crd.validate(spec_schema(), @core.field(app.json(), "spec"))
  let image = @core.text(@core.field(spec, "image"))
  if image.is_empty() {
    raise @core.Invalid("MoonApp image is empty")
  }
  let key = app.key()
  if !valid_app_name(key.name) {
    raise @core.Invalid("invalid MoonApp DNS subdomain name")
  }
  let service_name = service_name(key.ns, key.name)
  let labels : Json = {
    "app.kubernetes.io/instance": if key.name.length() <= 63 {
      key.name
    } else {
      service_name
    },
    "app.kubernetes.io/managed-by": "moonoperator",
  }
  let meta : Json = { "name": key.name, "namespace": key.ns, "labels": labels }
  let deployment = @core.Resource::from_json({
    "apiVersion": "apps/v1",
    "kind": "Deployment",
    "metadata": meta,
    "spec": {
      "replicas": @core.field(spec, "replicas"),
      "selector": { "matchLabels": labels },
      "template": {
        "metadata": { "labels": labels },
        "spec": {
          "securityContext": {
            "runAsNonRoot": true,
            "seccompProfile": { "type": "RuntimeDefault" },
          },
          "containers": [
            {
              "name": "app",
              "image": image,
              "securityContext": {
                "allowPrivilegeEscalation": false,
                "capabilities": { "drop": ["ALL"] },
              },
              "resources": {
                "requests": { "cpu": "50m", "memory": "32Mi" },
                "limits": { "cpu": "500m", "memory": "128Mi" },
              },
              "ports": [
                {
                  "containerPort": @core.field(spec, "port"),
                  "protocol": "TCP",
                },
              ],
            },
          ],
        },
      },
    },
  }).controlled_by(app, dependent_type=deployment_type, owner_type=app_type)
  let service = @core.Resource::from_json({
    "apiVersion": "v1",
    "kind": "Service",
    "metadata": { "name": service_name, "namespace": key.ns, "labels": labels },
    "spec": {
      "selector": labels,
      "ports": [
        {
          "port": @core.field(spec, "port"),
          "targetPort": @core.field(spec, "port"),
          "protocol": "TCP",
        },
      ],
    },
  }).controlled_by(app, dependent_type=service_type, owner_type=app_type)
  [(deployment_type, deployment), (service_type, service)]
}

///|
fn merge_containers(current : Array[Json], app : Json) -> Json {
  let merged = current.copy()
  for index, container in current {
    if @core.field(container, "name") == @core.field(app, "name") {
      merged[index] = overlay(container, app)
      return Json::array(merged)
    }
  }
  merged.push(@core.copy_json(app))
  Json::array(merged)
}

///|
/// Merge desired object fields without removing server-assigned fields.
fn overlay(actual : Json, expected : Json) -> Json {
  match (actual, expected) {
    (Object(actual), Object(expected)) => {
      for key, value in expected {
        let current = actual.get(key).unwrap_or(Json::null())
        actual[key] = match (key, current, value) {
          ("selector", _, _) => @core.copy_json(value)
          ("containers", Array(containers), Array([app])) =>
            merge_containers(containers, app)
          ("ports", Array([port]), Array([desired])) =>
            Json::array([overlay(port, desired)])
          _ => overlay(current, value)
        }
      }
      Json::object(actual)
    }
    _ => @core.copy_json(expected)
  }
}

///|
pub async fn reconcile(
  client : @client.Client,
  key : @core.Key,
  adopt_unowned~ : Bool = false,
  retry_ownership_conflicts~ : Bool = false,
) -> @controller.Outcome {
  let app = client.get(app_type, key.ns, key.name) catch {
    @core.Api(404, _) => return Complete
    error => raise error
  }
  if app.deleting() {
    return Complete
  } // OwnerReference garbage collection owns children.
  let name_valid = valid_app_name(key.name)
  let mut spec_accepted = false
  let failure : Error? = try {
    let children = desired(app)
    spec_accepted = true
    apply_resources(client, app, children, adopt_unowned~)
    None
  } catch {
    error => Some(error)
  }
  if failure is Some(error) {
    let (accepted, reason, message) = match error {
      @core.Invalid(_) =>
        (
          spec_accepted,
          if spec_accepted {
            "OwnershipConflict"
          } else if !name_valid {
            "InvalidApplicationName"
          } else {
            "InvalidSpec"
          },
          "Check the spec and child resource ownership",
        )
      @core.Api(403, _) =>
        (
          true, "Forbidden", "ServiceAccount permissions do not allow the requested operation",
        )
      @core.Api(409, _) =>
        (
          true, "Conflict", "A resource changed concurrently; reconciliation will retry",
        )
      @core.Api(_, _) =>
        (true, "ApiFailure", "A Kubernetes API operation failed")
      _ =>
        (
          true, "ReconcileFailure", "Reconciliation failed; consult the safe operator event log",
        )
    }
    // Do not replace an original failure if status writing also fails.
    publish_status(client, app, accepted~, applied=false, reason~, message~) catch {
      _ => ()
    }
    if retry_ownership_conflicts && reason == "OwnershipConflict" {
      return RequeueAfter(30000)
    }
    raise error
  }
  publish_status(
    client,
    app,
    accepted=true,
    applied=true,
    service_name=service_name(key.ns, key.name),
    reason="ResourcesApplied",
    message="Desired Deployment and Service API resources have been applied",
  )
  RequeueAfter(30000)
}

///|
async fn apply_resources(
  client : @client.Client,
  app : @core.Resource,
  children : Array[(@core.ResourceType, @core.Resource)],
  adopt_unowned~ : Bool,
) -> Unit {
  let writes : Array[(@core.ResourceType, @core.Resource, Bool)] = []
  for (kind, expected) in children {
    let key = expected.key()
    let existing = try client.get(kind, key.ns, key.name) catch {
      @core.Api(404, _) => None
      error => raise error
    } noraise {
      resource => Some(resource)
    }
    match existing {
      None => writes.push((kind, expected, true))
      Some(actual) => {
        let references = @core.field(actual.metadata(), "ownerReferences")
        let ours = match references {
          Array(refs) =>
            refs.any(entry => {
              @core.field(entry, "controller") == Json::boolean(true) &&
              @core.field(entry, "uid") == @core.field(app.metadata(), "uid")
            })
          _ => false
        }
        if !ours && (!adopt_unowned || key.name != app.key().name) {
          raise @core.Invalid("refusing to adopt an existing resource")
        }
        // Explicit adoption still rejects a foreign controlling owner.
        let owned = actual.controlled_by(
          app,
          dependent_type=kind,
          owner_type=app_type,
        )
        if kind.gvk == deployment_type.gvk &&
          @core.field(@core.field(actual.json(), "spec"), "selector") !=
          @core.field(@core.field(expected.json(), "spec"), "selector") {
          raise @core.Invalid(
            "existing Deployment selector requires explicit migration",
          )
        }
        // Owner references have merge-by-identity semantics, not array replacement.
        let expected = expected.with_metadata(
          "ownerReferences",
          @core.field(owned.metadata(), "ownerReferences"),
        )
        let merged = overlay(owned.json(), expected.json())
        if actual.json() != merged {
          writes.push((kind, @core.Resource::from_json(merged), false))
        }
      }
    }
  }
  // Kubernetes writes can still fail independently after preflight.
  for (kind, resource, create) in writes {
    if create {
      ignore(client.create(kind, resource))
    } else {
      ignore(client.update(kind, resource))
    }
  }
}
