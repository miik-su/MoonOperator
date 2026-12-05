# MoonOperator v0.1.4 Linux amd64 candidate verification

The [candidate workflow](https://github.com/miik-su/MoonOperator/actions/runs/47525538003)
built `50de46056f2e665b34c7e6af62af1e13c4875fa3` from separate clean
directories on two GitHub-hosted Ubuntu 24.04 amd64 runners, with empty Docker
build caches. The [runner A](runner-a.json) and [runner B](runner-b.json) receipts
record distinct Linux boot hashes and source directories. The [image A](image-a.json)
and [image B](image-b.json) receipts match byte for byte, including image ID
`sha256:137a695bf178db6321b782b33f86a8763dfc2732066bacf598e04844497fc6fb`,
filesystem layer and executable SHA-256. The module source digests and both
package inventories also matched.

The [archive reloaded in Kind](kind-deployment.json) started the operator on
[Kubernetes 1.37.0](kubernetes.json). The operator applied the MoonApp resources
and reconciled the Service from port 8080 to 8081. Real workload DNS and HTTP
are covered separately by the
[three-version Service acceptance](../202612-service-acceptance/README.md).

## Runtime packages and license materials

The [runtime inventory](runtime-source-packages.tsv) records OpenSSL
`3.0.13-0ubuntu3.18` and the refreshed CA certificate package from Ubuntu's
`20261205T000000Z` signed snapshot. The
[Ubuntu OpenSSL security update](https://ubuntu.com/security/notices/USN-9466-1)
resolves the four OpenSSL advisories found in the earlier candidate.
[Trivy 0.76.2](trivy-version.txt) scanned the three Ubuntu runtime packages.
The [scan summary](os-scan-summary.json) records zero fixable findings in that
database snapshot and six medium-severity glibc findings with no fixed version
reported. See the [licensing guide](../../../LICENSING.md) for component terms
and redistribution requirements.

Packaging verified the Ubuntu archive signature and the SHA-256 digest and size
of every source file against the signed index. The
[system source manifest](system-source-manifest.json) covers CA certificates,
GCC, glibc and OpenSSL. An independent local check also matched 14 SHA-256
digests for the index and source files, and confirmed that the project archive
contains the exact candidate commit and project license and notices.

## GitHub draft

The [draft receipt](draft-verification.json) records GitHub release ID
`470350618` with `draft: true` and no publication timestamp. All five
authenticated draft downloads matched the size and SHA-256 from GitHub.
The image and both source archives also matched the
[release manifest](release-manifest.json) and [SHA256SUMS](SHA256SUMS).
GitHub still lists the v0.1.3 draft and the public v0.1.0, v0.1.1 and v0.1.2
releases. Public download and rebuild acceptance is a separate step after
publication.
