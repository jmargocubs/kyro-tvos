# Packaging and publishing reference (nonbinding)

Nonbinding reference documentation, preserved from earlier AGENTS.md
packaging/publishing mandates during the 2026-12-11 simplification.
This file is knowledge, not standing instructions: it does not mandate
destinations, methods, or cadence, and it does not authorize any new
publishing destination or public release. Public publishing always
requires explicit owner authorization for the specific release (see
AGENTS.md authorization boundaries).

Artifact naming convention (historical): `Kyro-X-tvOS-v[version]-Build[number]-Unsigned.ipa`.

## Distribution stages (mechanics as previously practiced)

Build → verify the IPA (`scripts/verify-marquee-tv.py`) → deliver
privately (T3 chat attachment, local file) → publish. Nullsign was the
default public channel: publish verified IPAs with
`feather-apps/scripts/publish_ipa.py` from a clean clone, then run
`scripts/release-source.sh <release-tag>` so the matching source
archive sits beside the IPA. A problem with public publishing never
blocked private delivery.

## Source and licensing mechanics

Kyro X is AGPL-3.0 and may be public. Each public IPA gets its
Corresponding Source archive from `scripts/release-source.sh`, which
archives committed HEAD with pinned package and native-library
sources, rebuild/relink instructions
(`scripts/ci/REBUILD-SOURCE.md`), and fails on unreviewed gitleaks
hits (`.gitleaksignore`) or signing files. Third-party marks and their
provenance are in `iosApp/iosApp/ThirdPartyLogos.xcassets/README.md`.

## Build and publication mechanics (as previously practiced)

Nullsign listing: match by bundle ID `com.cubbiestream.kyro.tvos.marquee`
(publisher ID `kyro-marquee-tv`), not the legacy `kyro-tvos` listing.
Publish with:

```sh
python3 scripts/publish_ipa.py <ipa> --app kyro-marquee-tv --version <v> --build <n> --notes "…" --approved   # in a clean feather-apps clone
scripts/release-source.sh kyro-tvos-marquee-v<v>-build<n>                                                       # in this repo, HEAD = IPA source
```

Verify the live catalog lists the build and the download checksum
matches. GitHub Actions in the Kyro X repositories are off; enable
them when useful. The tvOS source release script also synchronizes
the separate public snapshot repository. See
[the public source workflow](kyro-development/public-tvos-source.md).

## Pull-request evidence workflow (upstream Silo practice, nonbinding)

Every pull request that changes what a user sees previously required
evidence as `CONTRIBUTING.md#show-visible-changes` defines:
before-and-after captures of the same screen with the same data, a
short recording when motion/timing/focus matters, captures for each
reachable device (or why a device is unaffected). Evidence was
attached under the PR body's `Evidence:` heading or published with
`npx @silo-server/evidence publish <folder> --pr <number>` (only
maintainers and the PR author can open a published page; GitHub has
no API for attaching PR images). Check media for private information
before it goes on GitHub; when publishing exits 4, ask the developer
to run `npx @silo-server/evidence login`; never approve that login or
read the saved key; never commit PR-only assets such as
`.github/pr-assets/`. PR babysitting previously meant polling checks
and review comments created after the last push, verifying bot
findings against source, fixing real issues, dismissing false
positives with a written reason, and stopping when the latest commit
was green.
