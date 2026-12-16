# Kyro X — tvOS Release Ledger

## Build 19 — Home artwork (published)

- Source: `11fe85859289f1aef2f1ceada382091998cc96c4`, local `main`, not pushed.
- `Kyro-X-tvOS-v1.0.0-Build19-Unsigned.ipa`: 30,684,684 bytes; unsigned arm64; minimum tvOS 26.0;
  bundle `com.cubbiestream.kyro.tvos.marquee`; SHA-256
  `6ff14ef5538cf62205bd2625b0d41015f0600387af21a17935ce3ae31abc43de`. Verified via
  `scripts/verify-marquee-tv.py`.
- Local source snapshot (`git archive`, not the full Corresponding Source):
  `iosApp/artifacts/Kyro-X-tvOS-v1.0.0-Build19-source-11fe8585.tar.gz`, SHA-256
  `c6b33c80d01ffbae18af52098bbf10bf1525edb17d544041bfc34580803d4427`.
- T3 attachment delivered (`mcp:72be9f7f-0208-45e1-8c25-f86fb3a17e77`).
- Published 2026-12-16 on explicit owner authorization. Release source `11fe8585`; Corresponding
  Source export `a62c5a13e7820fbcaa48acd1c0e7fbfae4397155` (differs only by ledger and
  `.gitleaksignore` line reconciliation; zero binary impact).
  [Release](https://github.com/jmargocubs/Kyro/releases/tag/kyro-tvos-marquee-v1.0.0-build19) and
  `Silo-source-a62c5a13e7820fbcaa48acd1c0e7fbfae4397155.tar.gz` (SHA-256
  `3608681ace1a69bf9b81ad19674c58a3e6d5729ec0a41038e146139d562bf416`) are public;
  [public snapshot](https://github.com/jmargocubs/kyro-x-tvos/commit/87feb83a75dd2ef25d17642747d44a9b4f413cc0)
  passed gitleaks and 12 export fixtures.
- Both live Nullsign catalogs (`source.json`, `tvos-source.json`; catalog commit `40295f29`) head
  Build 19 and retain Builds 18 through 13 and earlier. Live IPA download SHA-256 matched.
  [Validate](https://github.com/jmargocubs/feather-apps/actions/runs/49909508775) and
  [Pages deploy](https://github.com/jmargocubs/feather-apps/actions/runs/49909508514) succeeded.
- Physical acceptance is pending. No simulator or device was used.

## Build 18 — Playback startup telemetry & channel-switching optimization

- Release source: `6d2316cab6e15f2be712cdc8e7004ef02c980b9e` (includes `3f1214330cdb05ab0a6f46a5f3802666a5991953`).
  Generic-tvOS Release build, 439 radio/lifecycle checks, all Sports Intelligence Engine 2.0 host
  benchmarks (10,002-ch tap-match `p50/p95` `2.40/2.55 ms -> 0.0004/0.0005 ms`), 4-tier startup
  telemetry checks (`displayLayerReady` via `AetherEngine.$hasFirstFrameReadyForDisplay` vs
  `decodedDimensionsProxy` vs `motionProxyOnly`, `trueHardwarePresentMS = nil`), and deterministic
  loopback relay cancellation/token-attribution checks passed. See
  [docs/tvos-playback-startup.md](docs/tvos-playback-startup.md).
- `Kyro-X-tvOS-v1.0.0-Build18-Unsigned.ipa`: 30,540,680 bytes; unsigned arm64;
  minimum tvOS 26.0; bundle `com.cubbiestream.kyro.tvos.marquee`; SHA-256
  `e8be04129debd31563e390af4c98bdea98052b3f7b2660ba777c95ebd008ffe5`. Verified via
  `scripts/verify-marquee-tv.py`.
- T3 attachment delivered (`mcp:ad9be25a-63e1-4a0d-8046-edcce04c8e33`).
  [Release](https://github.com/jmargocubs/Kyro/releases/tag/kyro-tvos-marquee-v1.0.0-build18)
  and matching Corresponding Source (`Silo-source-6d2316cab6e15f2be712cdc8e7004ef02c980b9e.tar.gz`,
  SHA-256 `b9820e6f3710c25d3356e362a486494bcdcebdb785816e1610a264f899412833`) are public. The
  [public source snapshot](https://github.com/jmargocubs/kyro-x-tvos/commit/40a5deb706daae79f4a9293d7d21e08f7427a05a)
  passed gitleaks and 12 export fixtures.
- Both live Nullsign catalogs (`source.json` and `tvos-source.json`) head Build 18 and retain
  Builds 17, 16, 15, 14, and 13 (and earlier) for rollback (catalog commit `9d2b86b80bbb346deb4fa76df7321ff5ef2b2ded`).
  The live IPA download SHA-256 matched. Catalog
  [validation](https://github.com/jmargocubs/feather-apps/actions/runs/49036664767) and
  [Pages deployment](https://github.com/jmargocubs/feather-apps/actions/runs/49036665021) succeeded.
- Physical acceptance is pending. No simulator or device was used.

## Build 17 — Sports Intelligence Engine 2.0 consolidated release

- Release source: `4711e920902184f70c1df414b9c32893c26e3e69` (`.gitleaksignore` line-number
  reconciliation commit `17ee9d368a3b88aae8e013e490ab9989bff18749` for Corresponding Source export;
  zero binary impact). Generic-tvOS Release build, 439 radio/lifecycle checks, and all Sports
  Intelligence Engine 2.0 host benchmarks (frozen 183+1 corpus, 64-event held-out suite, 40k stress,
  extended adapters, all 6 pillars) passed. See [Engine 2.0 evidence](docs/tvos-sports-intelligence-v2.md).
- `Kyro-X-tvOS-v1.0.0-Build17-Unsigned.ipa`: 30,514,769 bytes; unsigned arm64;
  minimum tvOS 26.0; bundle `com.cubbiestream.kyro.tvos.marquee`; SHA-256
  `030d410102b63ab543df512193167c5155f5e81bd0020070afa8d33ada54b2df`. Verified via
  `scripts/verify-marquee-tv.py`.
- T3 attachment delivered (`mcp:4c1b81d4-fccc-4632-af67-9ea2c897ef0c`).
  [Release](https://github.com/jmargocubs/Kyro/releases/tag/kyro-tvos-marquee-v1.0.0-build17)
  and matching Corresponding Source (`Silo-source-17ee9d368a3b88aae8e013e490ab9989bff18749.tar.gz`,
  SHA-256 `d02db0072369ad52e587f7f3498e5851fcbad00acb079cc7ad83fb8ade98e83f`) are public. The
  [public source snapshot](https://github.com/jmargocubs/kyro-x-tvos/commit/719ff6105712db9f039ec3d297fd275f00904781)
  passed gitleaks and 12 export fixtures.
- Both live Nullsign catalogs (`source.json` and `tvos-source.json`) list Build 17 and retain
  Builds 16, 15, 14, and 13 for rollback. The live IPA download SHA-256 matched. Catalog
  [validation](https://github.com/jmargocubs/feather-apps/actions/runs/48897818085) and
  [Pages deployment](https://github.com/jmargocubs/feather-apps/actions/runs/48897818045) succeeded.
- Physical acceptance is pending. No simulator or device was used.

## Build 16 — catch-up plus dedicated tennis feeds

- Release source: `770966cb87c6515ae861ea33ac203d8541dd04bf`. Generic-tvOS
  Release compilation, 439 radio/lifecycle checks and 33 Sports/catch-up checks
  passed. See [Sports identity evidence](docs/tvos-tennis-identity.md).
- `Kyro-X-tvOS-v1.0.0-Build16-Unsigned.ipa`: 30,291,255 bytes; unsigned arm64;
  minimum tvOS 26.0; SHA-256
  `7e7425ce0407f8d03cd3f594771ddcff483d7975e36ea573d55e840d85a0d907`.
- T3 attachment delivered. [Release](https://github.com/jmargocubs/Kyro/releases/tag/kyro-tvos-marquee-v1.0.0-build16)
  and matching Corresponding Source are public. The
  [source snapshot](https://github.com/jmargocubs/kyro-x-tvos/commit/9e87e07d737266c4db02a954bff7c5467c022560)
  passed export checks and archive fixtures.
- Both live Nullsign catalogs list Build 16 and retain Builds 15, 14, and 13.
  The live IPA's SHA-256 matched. Catalog validation passed; a fresh run of the
  normal [Pages deployment](https://github.com/jmargocubs/feather-apps/actions/runs/48824757587)
  succeeded after the original run's artifact lookup failed.
- Physical acceptance is pending. No simulator or device was used.

## Build 15 — catch-up acceptance build

- Release source: `2e2b3687b4b5683cbbd7d8064753a03c88b8eb8d`. Release
  compilation, 439 radio/lifecycle and 31 Sports/catch-up host checks passed.
- `Kyro-X-tvOS-v1.0.0-Build15-Unsigned.ipa`: 30,278,447 bytes; unsigned arm64;
  minimum tvOS 26.0. SHA-256
  `76a95ae8413bb7d6dda51daad5a43e7eda7406a38ec6dc7428bc66501d4329a9`.
- T3 attachment delivered and [published](https://github.com/jmargocubs/Kyro/releases/tag/kyro-tvos-marquee-v1.0.0-build15).
  Both live Nullsign catalogs list Build 15 and retain Builds 14 and 13. The
  live IPA download hash matched. Catalog validation and Pages deployment passed.
  The release includes matching Corresponding Source, synchronized to the
  [public tvOS repository](https://github.com/jmargocubs/kyro-x-tvos/commit/50836de2801cb787d5ac3cfaed92095f4d2cbcdd).
- Build 14 failed the owner's catch-up acceptance. Build 15 physical acceptance
  is pending; see the [checklist](docs/tvos-build15.md#apple-tv-acceptance--pending).
  The follow-up tennis report arrived after Build 15 was published and is not
  part of this IPA.

Keep development, packaging, publication, and owner physical acceptance as
separate facts. A build number in the artifact name is the owner-facing release
designation; `CFBundleVersion` is the monotonically increasing installed-app
counter. They happen to agree for Builds 11 and 12 based on the evidence below;
do not assume they always will.

| State | Build | Version / counter | Source | Evidence / status |
| --- | --- | --- | --- | --- |
| Development | 18 | `1.0.0` / `CFBundleVersion=18` | `6d2316cab6e15f2be712cdc8e7004ef02c980b9e` | Playback startup telemetry (`displayLayerReady` vs proxy) + channel-switching optimizations on top of Build 17. |
| Latest packaged | 18 | `1.0.0` / `CFBundleVersion=18` | same as development | [Verified unsigned arm64 IPA](iosApp/artifacts/Kyro-X-tvOS-v1.0.0-Build18-Unsigned.ipa). |
| Latest published | 18 | `1.0.0` / `CFBundleVersion=18` | same as packaged | [GitHub prerelease](https://github.com/jmargocubs/Kyro/releases/tag/kyro-tvos-marquee-v1.0.0-build18); live Nullsign download & catalogs verified (Build 17 and earlier retained). |
| Latest physically accepted | Unknown | Unknown | No verified physical acceptance for the current tvOS identity | Build 17 owner spot-check: `3/3` live sports events auto-selected and displayed live video (estimated `<=5s`, not timed). Timed startup and full Build 15–18 checklists remain pending. |

## Build 14 packaging and publication (performance only)

- Five host-verified performance passes; no new features. Details and
  measurements: [`docs/tvos-build14-performance.md`](docs/tvos-build14-performance.md).
- Packaged the pass 5 unsigned arm64 Release compile without another Xcode
  run. App and Top Shelf bundle IDs and the tvOS 26.0 minimum are unchanged;
  `scripts/verify-marquee-tv.py` passed for 1.0.0 (14).
- Source: `main` at `af07a38ad8943533761d0585b5c6dcb442dcbf26` plus the
  uncommitted worktree. `git diff --binary HEAD -- iosApp/iosApp iosApp/Tests`
  SHA-256: `59aee13e266707a566dd156d8b5e848431b8c996d0b54da1594a57826b96d75c`.
  No app source was pushed.
- Size: 30,284,059 bytes. SHA-256:
  `4c985273c47c4d61b92d5ac6648ffe8f885a6b5012df13ee5459b1ad2fb275ad`.
- Catalog commit `9ba17afa501b10c93efaaec57764f56c50193571` (from a clean
  clone). [Deploy Pages](https://github.com/jmargocubs/feather-apps/actions/runs/48708099592)
  passed, both live feeds return Build 14 (30,284,059 bytes, tvOS 26.0), and
  the release download matched the local SHA-256. The separate
  [Validate job](https://github.com/jmargocubs/feather-apps/actions/runs/48708099647)
  failed again on the pre-existing catalog test; no change was made to it.
- Apple TV acceptance is pending. No simulator or physical device was used.

## Build 13 packaging and publication

- Packaged the existing successful unsigned arm64 Release compile, without
  another Xcode run. App and Top Shelf bundle IDs and the tvOS 26.0 minimum
  are unchanged. The IPA passed ZIP, identity and security validation.
- Canonical `main` started and ended at `af07a38ad8943533761d0585b5c6dcb442dcbf26`.
  Build 13 is not that commit alone. The Build 13 app/test worktree diff
  (`git diff --binary HEAD -- iosApp/iosApp iosApp/Tests`) had SHA-256
  `d174f40fdba2eba7561f4c8322d4b7d6ed599c719964bd25395322069c24d42b`.
  The public release tag identifies the downloadable asset, not the private
  source revision. No app source was pushed.
- Size: 30,276,385 bytes. SHA-256:
  `d9d9a1584bd8fb71630fc1f42502ed5e767e852e400823a4c0bb3f0e544983f4`.
  T3 returned HTTP 204 and accepted the attachment.
- Catalog commit: `3185212f929cccc6de4bc1ce05f6a0b2c5dfb89c`.
  [Deploy Pages](https://github.com/jmargocubs/feather-apps/actions/runs/48645461633)
  passed, both live feeds returned Build 13, and the catalog download matched
  the local SHA-256. The separate
  [Validate job](https://github.com/jmargocubs/feather-apps/actions/runs/48645461984)
  failed on the iOS Rooms asset naming expectation; no change was made to it.
- [Apple TV acceptance](docs/tvos-build13.md#owner-acceptance--pending)
  remains pending. No simulator or physical device was used.

## Build 12 private packaging

Authorized by the current user request. Target artifact name:
`Kyro-X-tvOS-v1.0.0-Build12-Unsigned.ipa`. Preserve the Build 11 upgrade
identity: app `com.cubbiestream.kyro.tvos.marquee`, Top Shelf
`com.cubbiestream.kyro.tvos.marquee.topshelf`, group
`group.com.cubbiestream.kyro.tvos.marquee`, and keychain group
`com.cubbiestream.kyro.tvos.marquee.shared`. The display name must be `Kyro X`.
The source project's default `CURRENT_PROJECT_VERSION=92` is an inherited
upstream value, not this private release counter; the historical Build 12
Release compile explicitly passed `CURRENT_PROJECT_VERSION=12`, and Build 11's
shipped IPA contains `CFBundleVersion=11`. Retain this evidenced 11 → 12
upgrade sequence unless a later verified release ledger supersedes it.

Archive: `iosApp/artifacts/Kyro-X-tvOS-v1.0.0-Build12.xcarchive` (`ARCHIVE
SUCCEEDED`, Xcode 27.1, generic tvOS Release, arm64, signing disabled). The
archive and IPA Info.plists confirm app ID `com.cubbiestream.kyro.tvos.marquee`,
Top Shelf ID `com.cubbiestream.kyro.tvos.marquee.topshelf`, display name `Kyro
X`, build 12, and tvOS 26.0 minimum. App and extension executables are arm64
and unsigned. The app retains the Build 11 app-group/keychain entitlement
manifest and keychain metadata. ZIP integrity, archive paths, expected files,
and secret/signing-material filename scan passed `scripts/verify-marquee-tv.py`.

Distribution remains private for this assignment: no GitHub release, Nullsign
catalog update, or workflow was triggered. The Nullsign publisher's validation
refused this historical version/build combination: its current `kyro-tvos`
policy requires marketing version `1.0.12` for build 12, while the verified
Build 11 IPA and archived Build 12 compile establish `1.0.0` / counters 11 → 12.
That catalog policy did not change the evidenced upgrade sequence; no version
change or catalog update occurred for Build 12. Build 11 was the latest
published build at that point. The T3 IPA attachment is confirmed; physical
acceptance remains unknown. The verified Build 12 IPA was 23,384,062 bytes,
SHA-256 `b58ce83086f6557958f81d57135bd5aa018411750772c2a9e2b39b85832fbe2e`.

The first locally generated IPA candidate contained AppleDouble resource-fork
entries and failed the existing verifier. It was retained as
`iosApp/artifacts/Kyro-X-tvOS-v1.0.0-Build12-Unsigned-rejected-AppleDouble.ipa`
for audit; it was not delivered. Repackaging without resource forks produced
the verified IPA listed above.

### Build 14 Corresponding Source (2026-12-11)

- Source commit: `da14722e` (exact IPA source), archived at `ec3cd3c7`, which
  adds only `.gitleaksignore`, `scripts/release-source.sh` and logo
  provenance notes.
- Archive `Silo-source-ec3cd3c7c4e2a6001b2bac61c50b95b1bb76d3b8.tar.gz`, SHA-256
  `3e81e2dc8a867f823427fb3d02d86d9ae4b499b7a4af668a19f0c610991abbf0`, uploaded
  with its `.sha256` to the `kyro-tvos-marquee-v1.0.0-build14` release beside
  the IPA. gitleaks: no unreviewed findings.
