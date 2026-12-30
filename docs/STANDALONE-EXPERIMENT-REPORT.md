# Kyro X Standalone Experiment Report

Branch: `grok/standalone-app-experiment`  
Base: `kyro-tvos` `main` @ `da36e648`  
Worktree: `/Users/paolazanetti/.t3/worktrees/kyro-tvos-grok-standalone`  
Agent: Grok (experiment for Jon)  
Date: 2026-12-30

**No Xcode build, simulator, or fastlane run.** Claims about compile success are
by inspection only.

---

## What I analyzed

### Coupling split

Kyro X was already halfway to a standalone **Apple identity** and still deeply a
**Silo API client** in code.

**Already Kyro (kept):**

- Bundle IDs `com.cubbiestream.kyro*` (iOS/tvOS/macOS/extensions)
- App Group `group.com.cubbiestream.kyro`, keychain `com.cubbiestream.kyro.shared`
- URL scheme `kyro` (`AppEdition`, Info.plist); legacy `silo` accepted when
  `inheritsLegacyData`
- Display name `Kyro` on iOS/tvOS
- Product feature tree `iosApp/iosApp/Kyro/` and iPhone C3 brand assets

**Still Silo-fork identity (mostly deferred):**

- XcodeGen `name: Silo`, targets/modules `Silo` / `KyroTV` / `KyroMac`
- Signing filenames / xcconfig vars still `Silo*` / `SILO_*` (values are Kyro)
- README presented as “Silo Apple” + official Silo TestFlight link
- App chrome on some tvOS/macOS paths still used `SiloWordmark` / `SiloMark`
- macOS `AppBrand.name` was still `"Silo"`
- ~800 files mention `Silo` (many correctly — API, LAN, tests)

**Server/API seam (legitimate Silo names):**

- `SiloAPI` + `APIv2Client` → Silo `/api/v2`
- Bonjour `_silo._tcp` / `_silopair._tcp` / `_silocast._tcp`
- `SiloControl*` / `SiloFrame` LAN peer protocol
- Existing transport protocols (`ProfileSettingsTransport`, …)

### License / trademark

- Keep AGPL-3.0-or-later + App Store exception; preserve notices.
- `TRADEMARK.md` stays as Silo Media’s policy: Kyro must use its own identity;
  may say “compatible with / based on Silo”; must not use Silo marks as the
  app logo. Unmodified Silo marks OK only for referential UI.

Full plan: [`STANDALONE-APP-PLAN.md`](STANDALONE-APP-PLAN.md).

---

## Design chosen (opinionated)

| Decision | Choice |
| --- | --- |
| Product name | **Kyro X** |
| Icon / short UI name | **Kyro** (fits Springboard; open question if Jon wants “Kyro X” there) |
| Bundle IDs / keychain / app group | **Keep** — changing them orphans installs |
| Architecture | App shell → **`MediaServerClient`** → Silo adapter (`SiloAPI`) → HTTP |
| Upstream | Prefer **deliberate divergence** for product code; keep APIv2 wire close |
| Target/module rename (`Silo`→`Kyro`) | **Defer** until a build-verified PR |
| Global `Silo` string replace | **Do not** — would smash API/LAN/history |

---

## What changed (file-level)

### Docs / policy framing

| File | Change |
| --- | --- |
| `README.md` | Rewritten as Kyro X standalone; Silo credited as server + upstream; Silo TestFlight link removed as “ours” |
| `docs/STANDALONE-APP-PLAN.md` | New — inventory, architecture, phases, risks, non-goals |
| `docs/STANDALONE-EXPERIMENT-REPORT.md` | This report |
| `.gitignore` | Allowlist the two standalone docs under `docs/` |
| `AGENTS.md` | Kyro X product framing; keep Kyro bundle IDs; point at plan / `MediaServerClient` |
| `iosApp/Signing/Local.xcconfig.sample` | Note that Silo filenames are migration leftovers; values are Kyro |

### Code — branding

| File | Change |
| --- | --- |
| `Components/AppBrand.swift` | `name = "Kyro"` on all platforms; add `productName = "Kyro X"`; wordmark uses Kyro assets on iOS/tvOS/macOS |
| `Components/SiloWordmarkView.swift` | Documented as **referential Silo Server** artwork only |
| `DesignSystem/Marquee/MarqueeLayout.swift` | TV first-run header → `TVKyroWordmarkView` |
| `DesignSystem/Marquee/MarqueeTV.swift` | Setup app-icon illustration → `KyroXWordmark` |
| `macOS/MacSidebar.swift` | Sidebar mark → `AppWordmarkView` |

### Code — server-client seam

| File | Change |
| --- | --- |
| `Networking/MediaServerClient.swift` | **New** protocol + `SiloAPI` conformance + `MediaServerBackends.silo` |
| `Networking/SiloAPI.swift` | Header clarifies Silo adapter / `MediaServerClient` role |
| `Shared/SiloURLScheme.swift` | Renamed type to `KyroURLScheme`; `typealias SiloURLScheme = KyroURLScheme` |

### Explicitly unchanged (on purpose)

- Bundle IDs, entitlements group/keychain strings
- XcodeGen target / scheme / module names
- `APIv2*` types, Bonjour `_silo._*`, `SiloControl*`
- `TRADEMARK.md`, `LICENSE`, color asset names (`SiloPrimary`, …)
- `CONTRIBUTING.md` (still upstream-flavored; noted as follow-up)
- No push / PR / deploy

---

## Commits

```
9ab2b13d feat: start standalone identity seam and Kyro chrome
1f759af6 docs: frame Kyro X as a standalone Silo client
```

Plus a small docs follow-up on this branch that only updates this report section.


---

## Verification performed

- `plutil -lint` on main Info.plists and entitlements: OK
- Python assertions: README identity, no Silo TestFlight-as-ours, protocol file
  present, AppBrand Kyro-only chrome, URL scheme typealias, bundle IDs unchanged
- `git diff --stat` reviewed
- **Not verified:** `xcodegen generate`, `xcodebuild`, simulator, UI screenshots

Residual risk: `MediaServerClient`’s `nonisolated var apiV2Client` vs
`SiloAPI`’s `nonisolated let` should satisfy the protocol by inspection; an
unsigned compile would confirm. `AppWordmarkView` on tvOS depends on
`TVKyroWordmarkView` (already `#if os(tvOS)`).

---

## Remaining work (prioritized)

1. **Build-verify** this slice (unsigned `Silo` / `KyroTV` schemes) on a machine
   that can afford it.
2. Finish branding: scan remaining `SiloWordmarkView` / `SiloMark` call sites;
   keep only referential ones; update `CONTRIBUTING.md`.
3. Grow `MediaServerClient` and inject it at a few high-traffic UI entry points
   (home, auth, settings) instead of only documenting the seam.
4. Rename app-owned leftovers: Info.plist `SiloKeychainAccessGroup` → Kyro
   (dual-read), xcconfig file/var names `SILO_*` → `KYRO_*`.
5. **Separate PR:** XcodeGen project/target/module rename + CI/SweetPad/fastlane.
6. Decide upstream strategy (diverge vs wire-sync) and whether Springboard
   should say **Kyro** or **Kyro X**.
7. Optional: theme token rename (`SiloPrimary` → …) as its own visual pass.

---

## Open questions for Jon

1. Springboard display name: keep **Kyro** or switch to **Kyro X**?
2. Is deliberate divergence from `silo-apple` OK, or do you want ongoing rebase?
3. When (if ever) to burn a build-heavy target rename to `Kyro` / `KyroTV`?
4. Should Kyro X ever connect to non-Silo servers in v1, or is the protocol
   only future-proofing?
5. Any Silo TestFlight / ASC listing that Kyro should *replace* vs ignore?

---

## Uncertainties

- Exact ASC / Match ownership of `com.cubbiestream.kyro` (sample text still
  mentioned Silo Media’s team historically; not re-validated here).
- Whether every Marquee setup illustration that showed Silo was meant as
  server-referential; this experiment treated app chrome as Kyro.
- Screenshot paths under `project-images/silo-*` are still Silo-era captures;
  fine as historical UI shots, not as brand assets.
