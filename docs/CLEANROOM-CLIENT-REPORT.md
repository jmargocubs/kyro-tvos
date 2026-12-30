# Kyro X Clean-Room Client Report (tvOS worktree)

**Branch:** `grok/standalone-app-experiment`  
**Worktree:** `/Users/paolazanetti/.t3/worktrees/kyro-tvos-grok-standalone`  
**Agent:** Grok (Jon experiment)  
**Date:** 2026-12-30  

## Honesty frame (required)

Renaming and rebranding do **not** erase derivative-work history. Code copied
from Silo Apple remains Silo-derived under AGPL-3.0-or-later (+ App Store
exception). Attribution and license notices the license requires **must** be
retained. The only path to “not using Silo’s code” is a clean-room rewrite of
the derived parts from Silo API *behavior*. This report measures progress toward
that end state; it does **not** claim the apps are no longer Silo-derived.

---

## Baseline → after (this experiment)

| Metric | Baseline (pre-slice) | After `ec84e251` |
| --- | ---: | ---: |
| Swift files mentioning `Silo` | 757 | 763 |
| `Silo` mentions in `*.swift` lines | 2955 | 2973 |
| All files mentioning `Silo` (excl. `.git`/xcodeproj) | 832 | ~832+ (docs/adapter) |
| All `Silo` line hits (excl. `.git`/xcodeproj) | 3674 | (re-measure after docs) |
| Files still calling `SiloAPI.shared` | 62 | 62 |
| Files referencing `MediaServerGate` / session / adapter | 1 (thin protocol) | **7** |
| `SiloWordmarkView` / `SiloMark` app-chrome hits | residual | **2** (referential/docs) |

Swift `Silo` counts **rose slightly** because the new SiloAdapter quarantine
and MediaServer docs intentionally name Silo (license/adapter-internal). That
is classified below; leftover-to-fix identity chrome was driven down.

### Classification of remaining `Silo` mentions

| Class | Meaning | Action |
| --- | --- | --- |
| license/attribution | LICENSE, TRADEMARK, OpenSource notices | **Keep** |
| server-name-in-UI | User connects to a Silo server; discovery fallback name | **Keep** when truthful |
| adapter-internal | `SiloAPI`, `APIv2*`, Bonjour `_silo._*`, `SiloControl*` | Quarantine / rewrite later |
| leftover-to-fix | App chrome, clientName, PRODUCT_NAME as Silo | **Reduced this pass** |

---

## What is now Kyro-owned (this pass)

### Identity / branding

- `AppBrand.name = "Kyro"`, `productName = "Kyro X"` (prior commits + this)
- `AppWordmarkView` uses Kyro artwork; `SiloWordmarkView` documented referential-only
- `AppleDeviceIdentity.clientName` → `Kyro` / `Kyro Apple TV` / …
- `@main` type `KyroApp` (`typealias SiloApp = KyroApp`)
- Info.plist dual keys: `KyroKeychainAccessGroup`, `KyroBuildChannel`, `KyroSourceURL` (+ legacy `Silo*` readers)
- `PRODUCT_NAME`: `Kyro` / `KyroTV` with `PRODUCT_MODULE_NAME`: `Silo` / `SiloTV` (imports unchanged)
- Bundle IDs / app group / keychain group **unchanged** (`com.cubbiestream.kyro*`) — intentional for install continuity

### Clean-room client core

| Path | Role |
| --- | --- |
| `iosApp/iosApp/MediaServer/MediaServerKind.swift` | silo / jellyfin / plex / emby |
| `MediaServerCapabilities.swift` | capability flags |
| `KyroMediaModels.swift` | Kyro domain models + errors |
| `MediaServerClient.swift` | protocol + `MediaServerSession` + unsupported stubs |
| `MediaServerGate.swift` | UI facade |
| `SiloAdapter/*` | Quarantined Silo mapping + adapter (AGPL origin noted) |

### Multi-server seam

- `ServerEntry.serverKind` (default `.silo`, Codable)
- Setup pickers (iOS `ServerSetupView`, tvOS `TVServerSetupView`) — unsupported kinds fail gracefully
- `MediaServerSession.activate` on registry switch; `MediaServerGate.syncFromRegistry` on launch / Settings

### Call-site migration

- **Migrated to MediaServerGate / session:** ContentView appear, Settings `loadSettings`, registry switch activation, setup kind selection (~**4–7** of **62** `SiloAPI.shared` files ≈ **6–11%** of direct API call-site files).
- Home / Browse / Player / Live TV / Downloads / Pairing still talk to `SiloAPI` / `APIv2*` directly — **required next rewrite slices**.

---

## What remains Silo-derived (honest inventory)

### High priority rewrite order

1. **`Networking/APIv2/**` + `SiloAPI*.swift`** — wire client; rewrite from OpenAPI/behavior into adapter-only mapping (large; weeks).
2. **`Networking/HTTPClient.swift` / `TokenStore.swift` / auth screens** — keep generic transport; move Silo header/token quirks into adapter.
3. **`Control/SiloControl*` / Bonjour `_silo._*`** — Silo LAN protocols; keep as Silo adapter or optional plugin.
4. **Playback orchestration** (`Screens/Player/*`, Aether bridges) — Silo playback URLs/sessions; map through `preparePlayback`.
5. **Models.swift / wire DTOs** — replace UI dependence on `BrowseItem`/`ItemDetail` with `KyroMediaItem` gradually.
6. **Theme token names** (`SiloPrimary`, `.siloOnSurface`) — cosmetic rename pass.
7. **XcodeGen target names** `Silo`/`SiloTV` → `Kyro`/`KyroTV` + fix `@testable import` / schemes / CI (build-heavy).

### Feature preservation

All Jon/Kyro feature trees under `Kyro/`, Live TV, Sports, Radio, pairing, downloads, Watch Party remain in tree and are not deleted. Silo-only capabilities are gated via `MediaServerCapabilities` for future non-Silo servers; Silo path still exposes full `.silo` capabilities.

---

## Build evidence

| Check | Result |
| --- | --- |
| `cd iosApp && xcodegen generate` | **OK** — wrote `Silo.xcodeproj` |
| Unsigned compile | **PASS** — `xcodebuild -scheme SiloTV -destination 'generic/platform=tvOS' -jobs 2 CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build` → `** BUILD SUCCEEDED **`; product `KyroTV.app` (module still `SiloTV`) |
| Simulator | **Not run** (resource policy) |
| Push / PR / deploy | **Not done** (hard constraint) |

---

## Decisions for Jon

1. Springboard label: keep **Kyro** vs **Kyro X**?
2. When to burn the build-heavy **module/target rename** (`Silo` → `Kyro` imports)?
3. Priority order for clean-room rewrite of APIv2 vs playback vs LAN control?
4. Should Jellyfin/Plex stubs appear in production UI or behind a debug flag?
5. Accept that public distribution remains AGPL-bound while Silo-derived code remains?

## Commits (this experiment)

```
ec84e251 feat: clean-room MediaServer core, SiloAdapter, multi-server seam
b41f6fd5 docs: record standalone experiment commit SHAs in the report
9ab2b13d feat: start standalone identity seam and Kyro chrome
1f759af6 docs: frame Kyro X as a standalone Silo client
```
