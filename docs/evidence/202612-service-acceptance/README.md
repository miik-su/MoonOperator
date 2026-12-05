# December MoonApp Service acceptance

The November source baseline is `328f41f88718141b04ce951492576d22f19b72a2`.
The local naming regression failed on that baseline because the generated
Service name was `demo.app`. The server-side dry runs below independently
submitted that Service name and Kubernetes refused it. The fixed
[three-version workflow](https://github.com/miik-su/MoonOperator/actions/runs/47494148023)
ran `74afa4073248fd9259841be93ce334a6b1ac8540`. Each job compiled a fresh
MoonApp binary and installed it in a disposable Kind cluster from the
verified v0.1.2 runtime image.

| Kubernetes | Report | Artifact ID | ZIP SHA-256 |
| --- | --- | --- | --- |
| v1.35.8 | [Server rejection](moonapp-service-v1.35.8/service-baseline.json) · [Fixed behavior](moonapp-service-v1.35.8/service-acceptance.json) | 15921838412 | `2c27980c21e7ce12fd117df7305bd73453e1977ce022a2bec1de940ff0ae7f79` |
| v1.36.4 | [Server rejection](moonapp-service-v1.36.4/service-baseline.json) · [Fixed behavior](moonapp-service-v1.36.4/service-acceptance.json) | 15920864698 | `7e1f790542830521473d770cae051936bbcbdd82e0a96d9ad45a1859a486b6bf` |
| v1.37.0 | [Server rejection](moonapp-service-v1.37.0/service-baseline.json) · [Fixed behavior](moonapp-service-v1.37.0/service-acceptance.json) | 15921903072 | `d7993d879e6dc84c481dbac362726a11747ea7c3c7150ba3df16ca554ed1592b` |

Each cluster verified one conventional, one dotted and one 64-character
MoonApp name. The dotted name retained Deployment `demo.app` and produced
Service `mo-demo-app-9b72ec7938a04562` in the test namespace. The test verified
owner UIDs and selectors, at least one Ready EndpointSlice endpoint, and an
HTTP 200 with the expected NGINX page through the Service's cluster DNS name.
It repeated the checks after scaling to two replicas, then restarted the
operator and verified a fresh scale-down reconcile and HTTP access. Deletion
removed the owned Deployment and Service.

The first network run exposed an application startup race between Pod Ready
and the opened HTTP listener. The verified run waits for actual HTTP success
within a bounded window. The full Kind pipeline also encountered Ubuntu
snapshot 5xx errors on an earlier run. The separate Service workflow uses the
checksum-verified previously published runtime and the current source-built
operator and probe.

Source `3088b070d4689e0f04dd529c9cd4f5c781043ec8` has the same MoonApp implementation
as the three-version run. It passed [82 native tests and one hour of Linux synthetic load](https://github.com/miik-su/MoonOperator/actions/runs/47342596217).
The soak took 3,600,004 ms and 318,042,197 iterations. It finished with
0 pending keys and 1,000 cached objects.
See the [native report](full-native/release-validation-report.json) and
[soak report](linux-soak/soak-report.json). [RC1 acceptance](https://github.com/miik-su/MoonOperator/actions/runs/47494147972)
also checked the source build, focused tests, TLS behavior, and public package
consumer.
