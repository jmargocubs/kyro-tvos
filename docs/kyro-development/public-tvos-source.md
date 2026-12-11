# Kyro X tvOS public source

[Public repository](https://github.com/jmargocubs/kyro-x-tvos) carries reviewed
tvOS release snapshots. The canonical development repository remains private,
with its original history and tags. Do not mirror refs or copy its Git metadata.

## Release synchronization

`scripts/release-source.sh <tvOS-release-tag>` uploads the exact corresponding
source archive and checksum to the release host. It then invokes
`scripts/public-tvos/sync.sh <tvOS-release-tag> --publish`. The exporter reads
committed source, projects only the tvOS build graph, excludes local files and
release artifacts, and records the source revision in `SOURCE.json`. The public
repository advances by ordinary fast-forward commits using a GitHub no-reply
identity. The sync uses the maintainer's existing authenticated Git/GitHub CLI
session; public CI has no private credentials. A failed sync does not revoke or
replace the existing IPA or corresponding source attachment.

Use `bash scripts/public-tvos/sync.sh <tvOS-release-tag>` to validate an export
without publishing. To retry only the public snapshot after a release's source
archive is already verified, run the same command with `--publish` from the
exact reviewed release checkout. Do not sync older releases over newer ones.

Public CI checks the source archive tooling and attempts a full unsigned Apple
TV build with a changed local AetherEngine. Its linker proof is separate from
the native SwiftLibass rebuild instructions and from physical acceptance.

Initial public snapshot: `ffeff54b8626114c24348dab0a3381bb3a76e3f8` (Build 14).
Snapshot `0fb1c7c1626242819460333824f2cfaf14ab18cc` retains two shared source
files with legacy iOS names that the tvOS target needs. Project generation,
secret scanning, and all 12 source archive fixtures passed before public push.
The [verification run](https://github.com/jmargocubs/kyro-x-tvos/actions/runs/48813700515)
checks archive tooling and real modified-dependency linkage on the Xcode 27
runner. Local Xcode is also checking the corrected projection; expected proof
is an unsigned arm64 app containing `_kyro_public_relink_probe` with the other
package pins unchanged. Local log: `iosApp/artifacts/public-tvos-relink-recheck.log`.
