# Kyro X Clean-Room Client Report (tvOS worktree)

**Branch:** `grok/standalone-app-experiment`  
**Worktree:** `/Users/paolazanetti/.t3/worktrees/kyro-tvos-grok-standalone`  
**Agent:** Grok (Jon experiment)  
**Date:** 2026-12-30  
**HEAD (Round 2 close):** `25c6db1c`

## Honesty frame (required)

Renaming and rebranding do **not** erase derivative-work history. Code copied
from Silo Apple remains Silo-derived under AGPL-3.0-or-later (+ App Store
exception). Attribution and license notices the license requires **must** be
retained. The only path to “not using Silo’s code” is a clean-room rewrite of
the derived parts from Silo API *behavior*. This report measures progress toward
that end state; it does **not** claim the apps are no longer Silo-derived.

---

## Round 2 metrics (measured)

| Metric | Round 1 end (`1201bc4c`) | Round 2 end (`25c6db1c`) |
| --- | ---: | ---: |
| Files calling `SiloAPI.shared` (literal) | 62 | **3** |
| Files referencing `MediaServerGate` | ~7 | **63** |
| Files using transitional `MediaServerGate.silo` | 0 | **58** |
| Swift files under `iosApp/iosApp` mentioning `Silo` | ~763 | **269** |
| `Silo` line hits in those Swift files | ~2973 | **1134** |
| `Color.silo*` / `SiloTheme` chrome leftovers | many | **0** |
| Files using `Color.kyro*` / `KyroLayout` / `KyroPageBackdrop` | 0 | **239** |
| XcodeGen project / schemes | `Silo.xcodeproj` / mixed | **`Kyro.xcodeproj` / Kyro, KyroTV, KyroMac** |
| `PRODUCT_MODULE_NAME` | Silo / SiloTV (product Kyro*) | **Kyro / KyroTV** |

### Call-site migration (honest)

- **Literal `SiloAPI.shared` file count:** 62 → **3** (~**95%** of files no longer mention it). Remaining: `SiloAPI.swift` (definition/docs), `SiloAI.swift` (default init arg), `MediaServerClient.swift` (comment).
- **How UI reaches Silo today:** ~**58** files call `MediaServerGate.silo`, a transitional `nonisolated` accessor that still returns `SiloAPI.shared`. That is **gate routing**, not a full DTO/`KyroMediaItem` rewrite.
- Protocol ops on `MediaServerClient` / `MediaServerGate` cover auth/session, libraries, browse/search, detail, playback prepare/progress, downloads, requests, and Live TV where mapped in `SiloMediaServerAdapter`. Silo-only features stay behind `MediaServerCapabilities.silo`.
- **Not claimed:** APIv2 types, wire DTOs, and most UI still compile against Silo models. Clean-room rewrite of `Networking/APIv2/**` remains the bulk of derived surface.

### Classification of remaining `Silo` mentions

| Class | Meaning | Action |
| --- | --- | --- |
| license/attribution | LICENSE, TRADEMARK, OSS notices | **Keep** |
| server-name-in-UI | User connects to a Silo server; discovery / search copy | **Keep** when truthful |
| adapter-internal | `SiloAPI`, `APIv2*`, Bonjour `_silo._*`, `SiloControl*`, `SiloAdapter/` | Quarantine / rewrite later |
| notifications / search state | `.siloSessionExpired`, `coordinator.siloState` | Rename optional; not chrome |
| referential wordmark | `SiloWordmarkView` for truthful Silo branding | **Keep** |
| leftover-to-fix | App chrome tokens, module names | **Done this round** |

---

## What is now Kyro-owned (Rounds 1–2)

### Identity / branding

- `AppBrand.name = "Kyro"`, `productName = "Kyro X"`
- `AppWordmarkView` Kyro artwork; `SiloWordmarkView` referential-only
- `@main` type `KyroApp` (unused `SiloApp` typealias removed)
- `KyroURLScheme` with legacy `silo://` accepted on read when `inheritsLegacyData`
- Info.plist dual keys: `KyroKeychainAccessGroup` / `KyroBuildChannel` / `KyroSourceURL`
- Bundle IDs / app group / keychain group **unchanged** (`com.cubbiestream.kyro*`)

### Module / target rename

- XcodeGen `name: Kyro`; targets `Kyro`, `KyroTV`, `KyroMac`, extensions, tests
- Schemes `Kyro` / `KyroTV` / `KyroMac` / `KyroNoDebugger` / …
- `PRODUCT_MODULE_NAME`: **Kyro** / **KyroTV**; `@testable import Kyro`; tvOS tests `-module-alias Kyro=KyroTV`
- Signing xcconfigs renamed `Kyro*.xcconfig` (entitlement *filenames* still `Silo*.entitlements` where unchanged)

### Theme / tokens

- `Color.silo*` → `Color.kyro*`; `Font.silo*` → `Font.kyro*`; `SiloTheme` → `KyroLayout`; `SiloPageBackdrop` → `KyroPageBackdrop`
- Chrome buttons: `ChromePrimaryButtonStyle` / `ChromeSecondaryButtonStyle` (avoids clash with Rooms `KyroPrimaryButtonStyle` on iOS)
- DesignSystem glass file: `KyroMaterialGlass.swift`

### Clean-room client core

| Path | Role |
| --- | --- |
| `MediaServer/*` | Kind, capabilities, Kyro models, protocol, session, gate |
| `SiloAdapter/*` | Quarantined Silo mapping + adapter (AGPL origin noted) |

---

## Remains Silo-derived — rewrite order

1. **`Networking/APIv2/**` + `SiloAPI*.swift`** — behavior-based clean-room inside adapter (weeks).
2. Retire **`MediaServerGate.silo`** by finishing gate methods + mapping UI off Silo DTOs onto `KyroMediaItem`.
3. Auth / `TokenStore` / `HTTPClient` Silo quirks → adapter.
4. Playback + Live TV Silo contracts → `preparePlayback` / progress APIs.
5. `SiloControl*` / Bonjour `_silo._*` → adapter or optional plugin.
6. Notification names / search `siloState` cosmetic renames (optional).

Effort: APIv2+SiloAPI alone is the bulk of the derived surface (hundreds of files).

---

## Build evidence (Round 2)

| Check | Result |
| --- | --- |
| `cd iosApp && xcodegen generate` | **OK** — `Kyro.xcodeproj` |
| Unsigned tvOS after theme + module rename | **PASS** — `xcodebuild -project Kyro.xcodeproj -scheme KyroTV -destination 'generic/platform=tvOS' -jobs 2 CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r2-build2.log`; product `KyroTV.app`, module `KyroTV`) |
| Fallout fixed | `ChromePrimaryButtonStyle` in `CreateProfileView` |
| Simulator / IPA / push | **Not run / not done** |

---

## Round 2 commits (this worktree)

```
25c6db1c fix: drop unused SiloApp alias comment; clarify KyroURLScheme legacy read
a90a1580 fix: use ChromePrimaryButtonStyle after theme rename on tvOS
9c3eed9d fix: resolve theme rename fallout (URL scheme enum, button style clash)
0d3826e0 feat: rename XcodeGen targets/modules Silo/SiloTV to Kyro/KyroTV
ccb91194 fix: compute season display name in SiloDomainMapping without downloadDisplayName
c5fd583d feat: rename Kyro chrome design tokens and types off Silo names
c54d4596 feat: expand MediaServerGate and migrate UI off SiloAPI.shared
```
