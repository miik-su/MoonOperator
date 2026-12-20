# MoonApp election and webhooks

Build the current source and load `moonoperator:dev` on every test node.
Existing releases and draft images predate these modes. Install the ordinary
MoonApp CRD, ServiceAccount, RBAC and operator Deployment first. Use a disposable
namespace. The examples assume the Deployment and ServiceAccount names in
[operator.yaml](../config/operator.yaml).

## Switch from one pod to two candidates

Stop the original reconciler **before** enabling election. Mixing elected and
unelected writers can run multiple reconcilers. The following transition has a
short outage. Set `NS` to the installed namespace and check your context.

```sh
kubectl -n "$NS" scale deployment/moonoperator --replicas=0
kubectl -n "$NS" get pods -l app=moonoperator
# Continue only after all old operator pods have disappeared.
kubectl -n "$NS" apply -f config/ha.yaml
kubectl -n "$NS" patch deployment/moonoperator --type=strategic --patch-file=config/ha-patch.yaml
kubectl -n "$NS" rollout status deployment/moonoperator
kubectl -n "$NS" get lease moonoperator -o yaml
kubectl -n "$NS" get pods -l app=moonoperator -o custom-columns=NAME:.metadata.name,UID:.metadata.uid
```

The admin provisions a dedicated namespaced Lease. Candidates can only get
and update that named Lease through the extra Role. Each candidate receives
its pod UID through `MOONOPERATOR_LEADER_ID`. A successful resourceVersion
conditional update starts the informer and workers. A standby waits until a
held record remains unchanged for 15 seconds on its own clock. A new version
resets that interval. It polls every two seconds and retries acquisition
conflicts. A restarting holder also waits for expiry.

Renewals target three seconds between PUT start times with a three-second
request timeout. A response after 2.5 seconds leaves a 0.5-second wait.
Each renewal must still have more than three seconds left in the previous
eight-second window before sending. Renewal keeps the acquisition time and
transition count. Taking over from another holder refreshes the acquisition
time and increments the count. A missed window or failed update cancels the controller
group and exits the process. The reconciliation client rejects new requests
eight seconds after the last confirmed write began. The Deployment checks
`/healthz` for both pods. Only the active, synchronized controller can return
200 at `/readyz`. Check the Lease and readiness separately from rollout status.

This is cooperative failover. It cannot fence a paused process or recall
in-flight writes. Use idempotent operations and object version checks. Do
not delete or manually rewrite a live Lease. For rollback, scale to zero,
wait for all candidates to disappear, remove the leader ID from the pod
template and restore the single-pod manifest before removing election RBAC.

## Separate review server

`MOONOPERATOR_WEBHOOK_ONLY=1` runs a loopback HTTP server on port 9080
without loading Kubernetes credentials or starting controllers. The
[example](../config/reviews.yaml) runs two independent copies behind a Service.
Each pod uses a TLS proxy on 8443, disables token mounting and gives only the
proxy access to the `moonapp-reviews` TLS Secret. The certificate must cover
`moonapp-reviews.<namespace>.svc`. Restrict ingress to the API server, manage
certificate rotation and restart the proxy pods when replacing the Secret.
There is no client certificate authentication. The example is for isolated tests.

* POST `/validate` accepts v1 AdmissionReview requests for MoonApp v1
  CREATE/UPDATE, checks the local spec schema and rejects whitespace-only images.
  There is no mutation or status admission. A denial returns HTTP 200 with
  `allowed=false` and the request UID.
* POST `/convert` accepts v1 ConversionReview batches for MoonApp v1 and
  v1alpha1 with **identical schemas**. Only apiVersion changes. Ordering,
  metadata, spec and status are preserved. A bad item fails the whole batch.
  Keep v1 as the storage version. The default CRD remains v1 only.
* Other methods on either route return HTTP 405 with `Allow: POST`.
  Unknown paths return 404. The local backend has no built-in authentication.
* Each process accepts four concurrent connections, three seconds per request
  and up to 4 MiB of body data with strict JSON parsing and tree budgets.

The [Service workflow](../.github/workflows/service-acceptance.yml) creates a
disposable Kind cluster. Its 1.37 job exercises the two-pod failover first,
then issues a one-day test certificate, installs the review Service and uses
[the Kind script](../scripts/kind-e2e.mbtx) to register namespace-filtered
validation and **cluster-wide CRD conversion**. It checks admission decisions
and reads the stored v1 object as v1alpha1. The entire cluster is discarded.
Never point these fixtures at a shared cluster. Restore v1-only serving and
remove the validation registration before retiring a deployed review Service.
