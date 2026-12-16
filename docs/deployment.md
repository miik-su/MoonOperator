# MoonApp deployment and cleanup

The README's kubectl-proxy path is local development using the current kubeconfig
identity. It does not prove least-privilege runtime access. Use a disposable
context and ensure the same namespace is used for the generated bundle, MoonApp
and operator. The default is default; the scripts/kind-e2e.mbtx acceptance uses
only the explicitly named disposable kind-moonoperator-e2e context.

## Local process

Install the README's pinned MoonBit toolchain, kubectl and a development cluster.
Run moon update at the repository root. An authorized administrator generates
and applies the bundle, then waits for moonapps.moonoperator.dev Established.
Start kubectl proxy on loopback port 8001 and run cmd/moonapp in another terminal.
Apply config/moonapp.yaml and wait for `ResourcesApplied=True`. Use
`kubectl rollout status` for the Deployment when verifying Pod availability.
The complete command sequence is in the [README](../README.md#moonapp-on-a-development-cluster).
No Docker/Wasmtime is required for this path; the cluster pulls the example image.

To change namespaces, set MOONOPERATOR_NAMESPACE before both manifest generation
and operator execution, and pass that same namespace to kubectl. Environment
syntax differs between PowerShell (`$env:MOONOPERATOR_NAMESPACE='demo'`) and
POSIX shells (`export MOONOPERATOR_NAMESPACE=demo`). In PowerShell, set the
variable in each terminal that runs a MoonOperator command. Generate the bundle
with `moon run cmd/manifests --target native | Set-Content -Encoding utf8 install.json`.
Create the namespace before applying namespaced objects. MOONOPERATOR_KUBECONFIG selects a restricted HTTPS
bearer/CA-file kubeconfig instead of the loopback proxy. Supported fields and
explicit exclusions are in project-scope.md and transport/config.mbt.

## MoonApp child names and Service access

MoonApp accepts lowercase DNS-subdomain names up to 253 characters. Its
Deployment keeps the MoonApp name. The Service keeps names that begin with
a letter and fit the 63-character DNS-label rules. Other names receive a
stable `mo-<short-name>-<16-hex-digits>` Service name derived from the namespace
and original name. Short instance labels retain their existing value, including
dots. Long names use the derived value in the Deployment selector, Pod labels
and Service selector.

With the example controller running, use the same image as the `demo-app`
fixture to create a dotted-name MoonApp.

```sh
image=$(kubectl -n default get moonapp/demo-app -o jsonpath='{.spec.image}')
kubectl -n default apply -f - <<EOF
apiVersion: moonoperator.dev/v1
kind: MoonApp
metadata:
  name: demo.app
spec:
  image: "$image"
  replicas: 1
  port: 8080
EOF
kubectl -n default wait --for=condition=ResourcesApplied moonapp/demo.app --timeout=90s
```

After `ResourcesApplied=True`, read the actual Service name from status. The
following commands use the pinned NGINX example on port 8080.

```sh
kubectl -n default rollout status deployment/demo.app --timeout=120s
service=$(kubectl -n default get moonapp/demo.app -o jsonpath='{.status.serviceName}')
kubectl -n default get endpointslices -l "kubernetes.io/service-name=$service"
kubectl -n default port-forward "service/$service" 8080:8080
```

Use `curl --fail http://127.0.0.1:8080/` from a second terminal. From inside the
cluster the Service is available at `http://<service>.default.svc.cluster.local:8080/`.

Reconciliation checks both child objects and their owners before writing either
one. A derived Service with a different owner or without an owner is rejected.
An existing Deployment whose immutable selector differs from the expected value
requires an explicit migration. Review its owner and dependents before recreating
it in a controlled rollout. The operator leaves the conflicting objects in
place. Independent API writes can still partially succeed. The next reconcile
reuses successful children and fills in missing ones.

### Child field ownership and recovery

MoonApp owns the entire Service selector and one TCP port, including its
target port. Extra selector entries can exclude the intended Pods and are
removed. The controller updates the existing Service and retains its
clusterIP. Do not use the managed selector for separate canary routing.

The Deployment template manages the container named `app`. Reconciliation
preserves other containers in order and retains unspecified fields such as
`app.env` during scaling. The example owns the declared image, ports,
resource settings and security settings. This merge policy is specific to
MoonApp and does not implement general server-side apply.

The CLI reports ownership conflicts through status and checks again after
30 seconds. Check owner UIDs before moving a conflicting object or migrating
an immutable selector. The CLI never takes ownership automatically.
Library callers can set `retry_ownership_conflicts=true` to receive
`RequeueAfter(30000)` or use the default terminal error and re-enqueue the
parent key after resolving the conflict. Invalid specs still require correction.

## In-cluster process

To use the Linux amd64 release archive on a development cluster, download the
image, both source archives, `release-manifest.json` and `SHA256SUMS` from
[GitHub Release v0.1.2](https://github.com/miik-su/MoonOperator/releases/tag/v0.1.2),
verify the archive, and load it. The development manifest uses
`moonoperator:dev`, so tag the loaded image with that name before importing
it into your Kind cluster.

```sh
sha256sum --check --strict SHA256SUMS
docker load -i moonoperator-v0.1.2-linux-amd64-image.tar.gz
docker tag moonoperator:0.1.2 moonoperator:dev
```

## Rebuild the release image

Use Linux amd64 with GCC, OpenSSL development headers and Docker. After
verifying the release downloads, extract the project and its supplied
dependencies into a fresh directory. The core archive is also supplied.

```sh
mkdir release-source
tar -xzf moonoperator-v0.1.2-project-runtime-sources.tar.gz -C release-source
tar -xzf release-source/project.tar.gz -C release-source
cp -a release-source/mooncakes release-source/MoonOperator/.mooncakes
cp release-source/moonbit-core.tar.gz /tmp/core.tar.gz
cd release-source/MoonOperator
```

Download the pinned Linux SDK to `/tmp/moonbit.tar.gz` using the URL in
[the setup action](../.github/actions/setup-moonbit/action.yml). For a Git
checkout, also download the core archive from the action. Use the same
isolated scalar UTF SDK and system allocator as the release build.

```sh
sha256sum --check tools/moonbit-linux.sha256
sdk="$(mktemp -d)"
mkdir -p "$sdk/lib"
tar --exclude=./lib/simdutf.o --exclude=./lib/moonbit_simdutf.o -xzf /tmp/moonbit.tar.gz -C "$sdk"
tar -xzf /tmp/core.tar.gz -C "$sdk/lib"
test ! -e "$sdk/lib/simdutf.o"
test ! -e "$sdk/lib/moonbit_simdutf.o"
chmod +x "$sdk/bin/"* "$sdk/bin/internal/tcc"
export PATH="$sdk/bin:$PATH"
export MOON_TOOLCHAIN_ROOT="$sdk" MOONBIT_ALLOCATOR=system
moon -C "$sdk/lib/core" bundle --warn-list -a --all
moon update
```

For the extracted release source, `moon update` supplies the registry index.
The frozen build uses the module sources already copied into `.mooncakes`.

```sh
moon build --frozen cmd/moonapp cmd/manifests --target native --release
docker build --no-cache --target distribution -t moonoperator:dev .
```

For a Git checkout without the bundled module sources, omit `--frozen`.
The image build installs binary packages from the pinned Ubuntu snapshot.
The paired system source archive contains their source and packaging, plus the
compiler source for the linked runtime helper and startup objects.

### Reproduce the image ID

Run the [public release acceptance workflow](https://github.com/miik-su/MoonOperator/actions/workflows/published-release.yml)
from the current main branch. Set `tag` to an existing public release tag
in the form `vMAJOR.MINOR.PATCH`.

```sh
gh workflow run published-release.yml --ref main --repo miik-su/MoonOperator -f "tag=$tag"
```

The workflow downloads the public release assets anonymously and checks their
SHA-256 against GitHub's release metadata and `SHA256SUMS`. The workflow's
read-only token is used for release and commit metadata lookups. The workflow
checks that the project archive and release manifest identify the commit of the
published tag, then compiles the extracted project from the bundled module
sources with the pinned SDK and the GCC/glibc development package revisions in
the signed system source inventory. It builds the image without cache with the recorded
`SOURCE_DATE_EPOCH` and requires the rebuilt image ID, layer digest and
executable bytes to match the public image. The downloaded image is then
deployed to a disposable Kind cluster.

The strict acceptance workflow requires a reproducible release manifest with
`source_date_epoch` and `filesystem_layers`. Earlier releases have their
[historical acceptance records](evidence/20261124-published-release/README.md).

### Prepare a new release

1. Set the version in `moon.mod` and refresh the source SBOM. Run the
   [independent Linux amd64 release workflow](https://github.com/miik-su/MoonOperator/actions/workflows/release-candidate.yml)
   from the intended release ref. Leave `system_source_tag` empty to fetch
   exact Ubuntu and GCC sources using the signed index at the Dockerfile's
   pinned snapshot. To reuse a previously reviewed source archive, provide a
   public release tag whose archive covers exactly the same source revisions.
2. The comparison job requires the two clean builds to have the same image
   ID, layer digest, executable hash, module source digest and package
   records on runners with different Linux boot identifiers and source paths.
   It requires the candidate archive hashes, Kind deployment and package scan
   to pass. Packaging checks the Ubuntu archive signature and the exact runtime
   and builder source versions. Reused archives also require a GitHub asset digest match.
   The workflow writes the three archives, release manifest and `SHA256SUMS` to the
   `verified-release` artifact.
3. Set `create_draft=true` to have the workflow upload and verify all five
   files in a draft targeting the tested commit. The default is a packaging
   rehearsal. A draft for the same commit can resume with matching assets.
   Existing public releases, existing tags without a matching draft, and
   digest mismatches cause the draft step to fail.
4. Review and publish the draft in GitHub. Publication triggers the
   public download, rebuild and Kind checks. The manual dispatch above is
   also available for rechecking a published tag.

See the [release packaging and draft test results](evidence/20261125-release-draft/README.md).

## Install on Kind

config/operator.yaml uses a local image and imagePullPolicy Never for disposable
Kind acceptance. Load that Linux image into Kind before applying the deployment,
or adapt the image reference and pull policy for a reviewed registry artifact.
`distribution` assembles the application and the selected Linux amd64
runtime files. The broader `production` and `acceptance` targets are used for
internal CI.

From the project directory, set `cluster` to the name of your disposable Kind
cluster. Generate the CRD and namespaced RBAC before deploying the operator.

```sh
cluster=moonoperator-demo
namespace=moonoperator-demo
kind load docker-image moonoperator:dev --name "$cluster"
kubectl --context "kind-$cluster" create namespace "$namespace"
MOONOPERATOR_NAMESPACE="$namespace" moon run cmd/manifests --target native > bundle.json
kubectl --context "kind-$cluster" -n "$namespace" apply -f bundle.json
kubectl --context "kind-$cluster" wait --for=condition=Established crd/moonapps.moonoperator.dev --timeout=60s
kubectl --context "kind-$cluster" -n "$namespace" apply -f config/operator.yaml
kubectl --context "kind-$cluster" -n "$namespace" rollout status deployment/moonoperator --timeout=120s
```

The manifest generator also emits the diagnostics NetworkPolicy. The runtime reads
the projected ServiceAccount CA/token. The example runs as UID 65532 with a
read-only root, dropped capabilities, seccomp and 128 MiB memory limit. Keep
replicas=1. Additional replicas have no leader-election protection.

Diagnostics on the pod interface need an enforcing CNI and BOTH the allowed
monitoring namespace label and client-pod label. They have no built-in auth.
The supplied Calico acceptance checks actual deny/recovery; it is not proof for
default Kind or another CNI. Keep an authenticated proxy for broader exposure.

## Observe and clean up

ResourcesApplied=True confirms desired API operations at the observed generation;
it does not promise Pods are ready. The example Ready condition remains Unknown.
/healthz is a process response; /readyz additionally gates cache sync and a known
disconnect threshold. Neither is a universal cluster-health signal.

Delete the test MoonApp in the selected namespace to exercise owned child GC.
Stop local operator/proxy processes, or delete only the named example deployment
and namespaced resources you installed. Removing the CRD deletes its instances
cluster-wide and is a separate administrator decision. Runtime shutdown is
cooperative, queue/cache state is not persisted, and restart begins with LIST.
