# Kyro X Standalone App Plan

Experiment branch: `grok/standalone-app-experiment` (from `kyro-tvos` `main` @ `da36e648`).

## Goal

Make **Kyro X** its own product: a native Apple client that connects to a Silo
server (and, later, other compatible servers) over HTTP/API. Stop presenting as
a rebranded Silo Apple fork that carries Silo’s product identity.

This is not a server rewrite and not a blind rename of every `Silo` token in
the tree.

---

## Inventory snapshot (timeboxed)

### Already Kyro-owned (do not casually change)

| Surface | Current value | Notes |
| --- | --- | --- |
| iOS bundle ID | `com.cubbiestream.kyro` | Install / TestFlight continuity |
| tvOS bundle ID | `com.cubbiestream.kyro.tvos` | |
| macOS / extensions | `com.cubbiestream.kyro.*` | |
| App Group | `group.com.cubbiestream.kyro` | Top Shelf, shared state |
| Keychain group | `com.cubbiestream.kyro.shared` | Auth tokens |
| URL scheme | `kyro` (`AppEdition`, Info.plist) | Legacy `silo` / `continuum` aliases still accepted where `inheritsLegacyData` |
| CFBundleDisplayName | `Kyro X` | iOS hard-coded; tvOS via `SILO_TV_DISPLAY_NAME` (Jon 2026-12-30) |
| Kyro feature tree | `iosApp/iosApp/Kyro/` | Intro, sports, radio, shell, brand assets |
| iPhone wordmark | `KyroBrand` / C3 halo | Already non-Silo |

**Opinion:** keep these Apple identity values. Changing bundle ID or keychain
group would orphan existing installs and break shared keychain/Top Shelf. That
is a separate, deliberate migration — not part of “become standalone.”

### Still Silo-fork identity (must change over time)

| Surface | Examples | Risk |
| --- | --- | --- |
| Docs / README | “Silo Apple”, Silo TestFlight link as if it were Kyro’s | Low — fix first |
| XcodeGen project / targets | `name: Silo`, `PRODUCT_NAME: Silo` / `KyroTV` / `KyroMac` | High — Swift module names, schemes, CI, `@testable import` |
| Signing file names / xcconfig vars | `Silo.xcconfig`, `SILO_TV_BUNDLE_ID`, … | Medium — rename is mechanical but touches generate + Local.xcconfig habits |
| Info.plist custom keys | `SiloKeychainAccessGroup`, `SiloBuildChannel`, `SiloSourceURL` | Medium — readers in SharedStorage / diagnostics |
| App wordmark on tvOS/macOS paths | `AppWordmarkView` → `SiloWordmarkView`; Marquee `SiloMark` | Low/Medium — user-visible brand leak |
| macOS `AppBrand.name` | still `"Silo"` | Low |
| Asset catalog names | `SiloPrimary`, `SiloMark`, `SiloWordmark` | Medium — color tokens used widely; marks are trademark-sensitive |

### Server / API coupling (keep Silo names where they mean the protocol)

| Seam | Location | Role |
| --- | --- | --- |
| HTTP + session facade | `Networking/SiloAPI.swift` (+ `SiloAPI+*`) | App-wide actor over REST |
| v2 wire client | `Networking/APIv2/APIv2Client*.swift` | `/api/v2/*` Silo contract |
| Transport | `Networking/HTTPClient.swift`, `TokenStore` | Auth headers, refresh |
| Discovery / identity | `ServerIdentity.swift`, `ServerDiscovery.swift`, `ServerRegistry.swift` | Silo deployment identity |
| Bonjour | `_silo._tcp`, `_silopair._tcp`, `_silocast._tcp` | **Server protocol** — keep for Silo LAN discovery; Kyro also advertises `_kyrolive._tcp` / `_kyrosync._tcp` |
| Peer control | `Control/SiloControl*` | LAN remote control framing (`SiloFrame`) — Silo wire, not app brand |
| Existing mini-seams | `ProfileSettingsTransport`, `TitleArtTransport`, … | Pattern to extend |

**Natural seam:** UI / Kyro shell → **Media server client protocol** →
`SiloAPI`/`APIv2Client` (Silo adapter) → HTTP → Silo Server.

Do **not** rename `APIv2*` types or JSON field mappings to “Kyro”; those names
describe the Silo API version, not the app.

### License & trademark (plain language)

- **LICENSE:** AGPL-3.0-or-later (+ App Store exception in `APPSTORE-EXCEPTION.md`).
  Keep the license, copyright notices, and third-party notices. Kyro X as a
  distributed modified work remains AGPL-bound for corresponding source.
- **TRADEMARK.md:** Silo Media L.L.C. marks. Code freedom ≠ brand license.
  A standalone Kyro X **must**:
  - use its own name/logo as product identity;
  - **not** ship as “Silo”, “KyroTV”, “Silo Client”, etc.;
  - remove or stop using Silo logo/wordmark **as Kyro’s own brand**;
  - may keep unmodified Silo marks only for truthful referential UI
    (“Connect to Silo”, server-type badge);
  - may say “based on / fork of / compatible with Silo.”
- Keep `TRADEMARK.md` in-tree as the upstream brand policy we honor; do not
  rewrite it into a Kyro trademark doc.

---

## Proposed standalone identity

| Field | Value |
| --- | --- |
| Product | **Kyro X** |
| Short UI / SpringBoard / Top Shelf | **Kyro X** (Jon correction 2026-12-30) |
| Bundle IDs | Keep `com.cubbiestream.kyro*` |
| URL scheme | Keep `kyro` |
| Server relationship | First-party client for **Silo Server**; architecture allows other adapters later |
| Upstream | Derived from Silo Apple (`Silo-Server/silo-apple`); credit in README |

SpringBoard / Top Shelf / `AppBrand.name` / `CFBundleDisplayName` are all
**Kyro X**. Internal target, module, and `PRODUCT_NAME` values may stay
`Kyro` / `KyroTV`.

---

## Target architecture

```
┌─────────────────────────────────────────────┐
│  Kyro X app shell (SwiftUI)                 │
│  Kyro/, Screens/, tvOS/, DesignSystem/…     │
└───────────────────┬─────────────────────────┘
                    │ depends on
┌───────────────────▼─────────────────────────┐
│  MediaServerClient (app-owned protocol)     │
│  session, catalog, playback, settings…      │
└───────────────────┬─────────────────────────┘
                    │ implemented by
┌───────────────────▼─────────────────────────┐
│  SiloMediaServerClient (adapter)            │
│  today’s SiloAPI + APIv2Client              │
└───────────────────┬─────────────────────────┘
                    │ HTTP / Bonjour / LAN
┌───────────────────▼─────────────────────────┐
│  Silo Server (or future compatible backend) │
└─────────────────────────────────────────────┘
```

Phase-1 reality: introduce the protocol and document that `SiloAPI` **is** the
Silo adapter. Migrate call sites gradually; do not wrap every method on day one.

---

## Phased migration

### Phase 0 — Identity & docs (this experiment)

- Rewrite README as Kyro X; credit Silo as server + upstream; drop Silo
  TestFlight-as-ours.
- Stop using Silo wordmark/mark as the app’s own chrome on paths we touch.
- Introduce `MediaServerClient` and document the seam.
- Leave Xcode target/module names as `Silo`/`KyroTV` until a dedicated rename
  PR with `xcodegen` + unsigned compile verification.

### Phase 1 — Branding completion

- macOS + remaining Marquee surfaces on Kyro wordmark.
- Quarantine `SiloMark` / `SiloWordmark` to referential-only call sites (or
  delete if unused).
- Rename user-facing color asset *names* only when a theme pass can update
  all references (`SiloPrimary` → `KyroPrimary`, etc.).
- Align CONTRIBUTING / AGENTS “Silo Apple clients” wording with Kyro X.

### Phase 2 — Code seams

- Grow `MediaServerClient` to cover auth, home, library, playback entry points
  that UI actually needs.
- Keep `APIv2Client` as Silo-specific wire; optional second adapter later.
- Rename app-owned helpers (`SiloURLScheme` → `KyroURLScheme`) with
  typealiases for a transition window.
- Optionally rename Info.plist keys `Silo*` → `Kyro*` with dual-read.

### Phase 3 — Build identity (high risk, separate effort)

- XcodeGen `name: Kyro`, targets `Kyro` / `KyroTV` / `KyroMac`, schemes, test
  hosts, CI, SweetPad, fastlane.
- Requires build verification (out of scope for this experiment’s Mac limits).

### Phase 4 — Upstream strategy (decision)

Pick one and stick to it:

1. **Deliberate divergence** — Kyro X is the product; cherry-pick Silo Apple
   fixes occasionally; no expectation of clean merges.
2. **Adapter-shaped sync** — keep `Networking/APIv2` close to upstream; isolate
   Kyro UI/features so upstream pulls hurt less.
3. **Periodic fork rebase** — only if Jon wants long-term tracking; budget for
   conflict cost on every Silo rename.

**Recommendation:** (1) for product velocity, with (2) for the wire layer only.

---

## Risks

| Risk | Mitigation |
| --- | --- |
| Signing / TestFlight continuity | Do not change bundle IDs or team without an ASC plan |
| Keychain / App Group data loss | Keep groups; dual-read legacy services via `AppEdition.inheritsLegacyData` |
| Upstream merge pain | Avoid global `Silo`→`Kyro` renames in API/wire code |
| Trademark | Never present Silo marks as Kyro’s logo; keep TRADEMARK.md |
| Module rename breakage | Defer target rename until CI/build can prove green |
| Bonjour `_silo._*` removal | Would break LAN discovery against Silo Server — leave |

---

## Deliberately not done in this experiment

- Full Xcode / simulator / fastlane builds
- Renaming Xcode targets, schemes, or Swift modules (`Silo` → `Kyro`)
- Global find/replace of `Silo` across ~800+ files
- Changing bundle IDs, app groups, or keychain access groups
- Removing Bonjour `_silo._*` services
- Rewriting `TRADEMARK.md` or relicensing
- Push, PR, deploy, TestFlight, or App Store submission
- Editing any other checkout (`kyro-tvos` main worktree, `kyro-ios`, etc.)
