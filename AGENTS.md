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
- **Distribution:** stages are independent — a public-publishing problem never blocks private delivery. Public publishing requires explicit owner authorization for the specific release; this file authorizes no destination by default. Packaging/publishing mechanics: see `docs/packaging-reference.md` (nonbinding reference).
- **Source and licensing:** Kyro X is AGPL-3.0 and may be public. Keep signing/credential material out of source releases (see Security); mechanics in `docs/packaging-reference.md`.
- **Security:** never read, print or commit credentials or signing material (`iosApp/Signing/Local.xcconfig`, `.env*`, `*.p8`, `*.p12`, `*.mobileprovision`, `*.cer`, keychains). Don't change bundle identifiers or signing configuration without a reason.
- **Physical devices:** don't launch or control apps on the owner's devices unless asked in that session.
- **Release ledger:** `RELEASES.md` records source commit, packaged artifact, publication and physical acceptance as separate facts.
- **Names:** the app is `Kyro X`. Share functionality with iOS, not UI design.
## Project Structure & Module Organization

This repository is **Kyro X** — a standalone Apple client product that connects
to a Silo server (and is shaped for other compatible backends later). SwiftUI
app code lives under `iosApp/iosApp/` (product features under
`iosApp/iosApp/Kyro/`), tests in `iosApp/Tests/`, Top Shelf in `iosApp/TopShelf/`,
resources in `iosApp/Resources/`, and generated Xcode structure in
`iosApp/project.yml`. Apple TV playback notes live in `docs/tvos-player/`;
release automation lives in `fastlane/`. Standalone identity plan:
`docs/STANDALONE-APP-PLAN.md`.

XcodeGen project/target names may still say `Silo` / `KyroTV` during migration;
user-facing display name is **Kyro X**; bundle IDs and URL scheme remain
`com.cubbiestream.kyro*` / `kyro`. Do not rename targets without a dedicated
build-verified pass.

## Server workspace context

Kyro X talks to **Silo Server** over HTTP/API. Upstream Apple client history
lives in `Silo-Server/silo-apple`; the Go backend/web/API contracts live in
`silo-server`. When a task touches auth, API models, playback/session state,
library browsing, metadata display, or server-driven behavior, check whether
the server contract (and other clients) need coordinated changes. Do not force
server concerns into this repo, and do not treat Silo trademarks as Kyro
identity (see `TRADEMARK.md`).

## Build, Test, and Development Commands

- `cd iosApp && xcodegen generate` regenerates `Silo.xcodeproj` from `project.yml`; do this after target or source layout changes.
- Use the `mac-builder` skill's local simulator helper for iOS/tvOS build, boot,
  install, launch, and verification. Reuse the task's established simulator and
  preserve signing and keychain entitlements for authenticated runs.
- Use scheme `KyroTV` with a tvOS simulator destination for tvOS builds.
- Use scheme `KyroMac` with `platform=macOS` for macOS builds.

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

Building, packaging and testing IPAs is authorized without per-build
approval. Public publishing requires explicit owner authorization for
the specific release. Mechanics (Nullsign listing, publish/source
scripts, catalog verification): see `docs/packaging-reference.md`
(nonbinding reference).

## Coding Style & Naming Conventions

Use Swift 5 and SwiftUI naming conventions. Types use `PascalCase`; functions and properties use `camelCase`. Keep platform-specific code under the existing `iOS`, `tvOS`, or `macOS` folders and update `project.yml` instead of hand-editing generated `.xcodeproj` files. Preserve existing Kyro Apple bundle IDs (`com.cubbiestream.kyro*`) and keychain/app groups for install continuity. Leave Silo-named API/wire types alone unless you are deliberately migrating a seam behind `MediaServerClient`.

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

## Pull requests

Never create a pull request unless the developer explicitly asks for one.
Check media for private information before it goes on GitHub, and never
commit PR-only assets such as `.github/pr-assets/`. Former upstream
evidence/PR workflow: see `docs/packaging-reference.md` (nonbinding
reference).

## Security & Configuration Tips

Do not commit local signing overrides. Start from `iosApp/Signing/Local.xcconfig.sample`, create `iosApp/Signing/Local.xcconfig`, and regenerate with XcodeGen after signing changes. Keep App Store Connect keys, Match repo URLs, and team identifiers in environment variables only.

## Project memory

- `STATUS.md` — verified snapshot (branch/HEAD/dirty/blockers/next). Read it
  first; replace the snapshot at phase boundaries, do not append a diary.
- `ROADMAP.md` — sequencing and non-goals. `HANDOFF.md` — temporary transfer
  delta only; archive or delete it once the receiving agent acknowledges.
- The repo is the record and git/tests are the proof; conversation is a
  scratchpad. Do not redo work STATUS marks done without new evidence.
