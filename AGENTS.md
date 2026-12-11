# Repository Guidelines

## Kyro X working policy (owner revision, 2026-12-11)

This replaces all earlier owner rules about branches, approvals, packaging and
publishing. Newer owner instructions win over older ones. Owner preferences are
defaults: use engineering judgment, finish routine work, and investigate and fix
blockers instead of stopping. Escalate only what genuinely needs the owner.

- **Projects:** `Kyro X — tvOS` is `~/.t3/projects/kyro-tvos` (`jmargocubs/kyro-tvos`, `main`); `Kyro X — iOS` is `~/.t3/projects/kyro-ios` (`jmargocubs/kyro-ios`, `main`). Work on `main` with ordinary commits; create a branch or worktree when it is technically useful. `~/.t3/scratch/kyro-silo` and old `~/.t3/worktrees/kyro-*` checkouts are recovery material: leave them alone.
- **Before editing:** confirm the platform and checkout, note `git rev-parse HEAD`, and preserve uncommitted work that isn't yours.
- **Commits and pushes:** commit and push `main` to the Kyro X repositories when work is done. Never force-push or rewrite published history.
- **Builds:** build, package and test IPAs whenever useful; no per-build approval. This Mac has 8 GB RAM: one Xcode build at a time (check `pgrep -x xcodebuild`), `-jobs 2`, and never interrupt another session's build.
- **Distribution:** the stages are independent. Build → verify the IPA (`scripts/verify-marquee-tv.py`) → deliver privately (T3 chat attachment, local file) → publish. Nullsign is the default public channel: publish verified IPAs with `feather-apps/scripts/publish_ipa.py` from a clean clone, then run `scripts/release-source.sh <release-tag>` so the matching source archive sits beside the IPA. A problem with public publishing never blocks private delivery.
- **Source and licensing:** Kyro X is AGPL-3.0 and may be public. Each public IPA gets its Corresponding Source archive from `scripts/release-source.sh`, which archives committed HEAD with pinned package and native-library sources, rebuild/relink instructions (`scripts/ci/REBUILD-SOURCE.md`), and fails on unreviewed gitleaks hits (`.gitleaksignore`) or signing files. Third-party marks and their provenance are in `iosApp/iosApp/ThirdPartyLogos.xcassets/README.md`.
- **Security:** never read, print or commit credentials or signing material (`iosApp/Signing/Local.xcconfig`, `.env*`, `*.p8`, `*.p12`, `*.mobileprovision`, `*.cer`, keychains). Don't change bundle identifiers or signing configuration without a reason.
- **Physical devices:** don't launch or control apps on the owner's devices unless asked in that session.
- **Release ledger:** `RELEASES.md` records source commit, packaged artifact, publication and physical acceptance as separate facts.
- **Names:** the app is `Kyro X`; artifacts are `Kyro-X-tvOS-v[version]-Build[number]-Unsigned.ipa`. Share functionality with iOS, not UI design.
## Project Structure & Module Organization

This repository contains only the Silo Apple clients. SwiftUI app code lives under `iosApp/iosApp/`, tests live in `iosApp/Tests/`, Top Shelf code lives in `iosApp/TopShelf/`, resources live in `iosApp/Resources/`, and generated Xcode structure is controlled by `iosApp/project.yml`. Apple TV playback notes live in `docs/tvos-player/`; release automation lives in `fastlane/`.

## Silo Workspace Context

This repository is part of a broader multi-repo Silo workspace. The sibling
repositories are usually checked out alongside this repository.

- `silo-apple` owns iOS, tvOS, and macOS client code only.
- `silo-server` owns the Go backend, web admin UI, API contracts, auth/session
  behavior, catalog/scanner/playback services, database migrations, Jellyfin
  compatibility, and host-side plugin runtime.
- `silo-android` owns the Android phone and TV clients. When changing shared
  client behavior, compare Android so Apple and Android stay aligned.

When a task touches auth, API models, playback/session state, library browsing,
metadata display, or server-driven behavior, check whether the server and
Android client need coordinated changes. Do not force server concerns into this
repo.

## Build, Test, and Development Commands

- `cd iosApp && xcodegen generate` regenerates `Silo.xcodeproj` from `project.yml`; do this after target or source layout changes.
- Use the `mac-builder` skill's local simulator helper for iOS/tvOS build, boot,
  install, launch, and verification. Reuse the task's established simulator and
  preserve signing and keychain entitlements for authenticated runs.
- Use scheme `SiloTV` with a tvOS simulator destination for tvOS builds.
- Use scheme `SiloMac` with `platform=macOS` for macOS builds.

Follow `mac-builder` host routing for local and remote builds. Simulator boot and
reasonable build recovery are part of an authorized run; ask only for an ambiguous
target or a change that would lose protected state. Unsigned compilation with
`CODE_SIGNING_ALLOWED=NO` is compile-only evidence; do not install that artifact
for an authenticated run. See `docs/mac-builder.md` for setup and background.
Build recovery must follow the Mac Resource Limits in global instructions.

## Testing and devices

The test device is an Apple TV running unsigned IPAs installed through Nullsign.

- Prefer static checks and host check scripts (`scripts/run-*-host-checks.sh`,
  `scripts/run-tv-performance-host-bench.sh`); use the tvOS Simulator when it is
  the practical way to check a change. Don't add debug-only launch routes.
- Build a Release IPA when device testing is useful; avoid needless repeat
  archives. Never modify production authentication to support testing.

## Build and publication

Nullsign listing: match by bundle ID `com.cubbiestream.kyro.tvos.marquee`
(publisher ID `kyro-marquee-tv`), not the legacy `kyro-tvos` listing. Publish
with:

```sh
python3 scripts/publish_ipa.py <ipa> --app kyro-marquee-tv --version <v> --build <n> --notes "…" --approved   # in a clean feather-apps clone
scripts/release-source.sh kyro-tvos-marquee-v<v>-build<n>                                                       # in this repo, HEAD = IPA source
```

Verify the live catalog lists the build and the download checksum matches.
GitHub Actions in the Kyro X repositories are off; enable them when useful.
The tvOS source release script also synchronizes the separate public snapshot
repository. See [the public source workflow](docs/kyro-development/public-tvos-source.md).

## Coding Style & Naming Conventions

Use Swift 5 and SwiftUI naming conventions. Types use `PascalCase`; functions and properties use `camelCase`. Keep platform-specific code under the existing `iOS`, `tvOS`, or `macOS` folders and update `project.yml` instead of hand-editing generated `.xcodeproj` files. Preserve existing Apple bundle IDs and keychain groups during this migration for TestFlight continuity.

For tvOS focus work, read `docs/tvos-focus.md` before editing navigation,
menus, grids, or custom controls. Prefer a stable native focus graph or a
single composite focus owner; do not mix row-level focusable controls with
manual directional focus mutation.

## Testing Guidelines

Apple tests use XCTest under `iosApp/Tests/`. Add focused regression tests when
they meaningfully protect changed behavior; use rendered checks for visual changes.
Avoid tests that only mirror wording or implementation. Run relevant checks while
iterating and complete repository-required gates at their stated milestone.
Broaden or repeat testing only for new changes, failures, or unresolved risks.

## Writing

Run a final readability pass on every human-facing issue, pull request,
document, or status update.

- Lead with the outcome.
- Use concrete, plain language and active voice.
- Cut filler, stock framing, repetition, and promotional claims.
- Preserve meaning, evidence, citations, uncertainty, and established
  terminology.
- Never rewrite exact quotations, commands, logs, identifiers, API names, or
  contractual language.
- Match the tone to the audience and use only formatting that improves
  readability.

## Pull requests

Never create a pull request unless the developer explicitly asks for one.

Use a Conventional Commit title in plain language. Start the body with the
problem, explain the solution next, and end with the required AI disclosure,
including the exact model identifier, agent harness, and any other AI tooling.
Include repository-required issue links, validation evidence, risks, and
follow-up work.

- Keep one concern per pull request. Split changes that solve independent
  problems or can be reviewed and shipped separately.
- Every pull request that changes what a user sees must include evidence, as
  [Show visible changes](CONTRIBUTING.md#show-visible-changes) defines. That
  covers UI and UX changes and changes to which items appear or what they show,
  such as search results, home sections, recommendations, sorting, filtering,
  metadata, or artwork. Use before-and-after captures of the same screen with the
  same data, and a short recording when motion, timing, or focus matters.
  Capture each device the change can reach: iPhone, iPhone Duo (folded and
  open), iPad, Mac, and Apple TV, or say why a device is unaffected. Write
  `Evidence: none, no user-visible change` only when that is true.
- Attach evidence on GitHub under the PR body's Evidence heading, or publish it
  with `npx @silo-server/evidence publish <folder> --pr <number>` and put its
  `Evidence:` link there. Only Silo maintainers and the pull request's author can
  open a published page. GitHub has no API for attaching images to a pull
  request, so an agent either publishes with the CLI or gives the developer the
  captures to attach. Check media for private information before it goes on
  GitHub. When publishing exits 4, ask the developer to run
  `npx @silo-server/evidence login`; never approve that login or read the saved
  key. Never commit PR-only assets such as `.github/pr-assets/`.
- When babysitting a pull request, poll checks and review comments created
  after the last push. Verify bot findings against the source, fix real issues,
  and dismiss false positives with a written reason. Remain quiet when nothing
  new has appeared. Stop when the latest commit is green.

## Security & Configuration Tips

Do not commit local signing overrides. Start from `iosApp/Signing/Local.xcconfig.sample`, create `iosApp/Signing/Local.xcconfig`, and regenerate with XcodeGen after signing changes. Keep App Store Connect keys, Match repo URLs, and team identifiers in environment variables only.

## Project memory

- `STATUS.md` — verified snapshot (branch/HEAD/dirty/blockers/next). Read it
  first; replace the snapshot at phase boundaries, do not append a diary.
- `ROADMAP.md` — sequencing and non-goals. `HANDOFF.md` — temporary transfer
  delta only; archive or delete it once the receiving agent acknowledges.
- The repo is the record and git/tests are the proof; conversation is a
  scratchpad. Do not redo work STATUS marks done without new evidence.
