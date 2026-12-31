# Kyro X Clean-Room Client Report (tvOS worktree)

**Branch:** `grok/standalone-app-experiment`  
**Worktree:** `/Users/paolazanetti/.t3/worktrees/kyro-tvos-grok-standalone`  
**Agent:** Grok (Jon experiment)  
**Date:** 2026-12-30  
**Steering:** Jon 2026-12-30 — renames are cosmetic and do **not** count as progress; goal is clean-room ownership of app code.

## Honesty frame (required)

Renaming and rebranding do **not** erase derivative-work history. Code copied
from Silo Apple remains Silo-derived under AGPL-3.0-or-later (+ App Store
exception). Attribution and license notices the license requires **must** be
retained. The only path to “not using Silo’s code” is a clean-room rewrite of
the derived parts from Silo API *behavior* / public OpenAPI. This report
measures progress; it does **not** claim the apps are no longer Silo-derived.

---

## Round 33 — Route/Skyline/Marquee/EpisodeThumbCard → Kyro; catalog → SiloWire

### Inventory (measured at HEAD `41df4de6`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **967** (unchanged vs Round 32) |
| Total lines | **306,578** (−168 vs Round 32) |
| **silo_derived** | **862 files / 270,294 lines (88.2%)** |
| **jon_original** | **105 files / 36,284 lines (11.8%)** |
| Round 33 HEAD | `41df4de6` (Kyro live edges + SiloWire catalog page); docs tip `062828b6` |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `SILO_TV_DISPLAY_NAME` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 26,559 lines** (−36; deleted `SectionItem(kyro:)`; `APIv2CatalogPage` items are SiloWire) |
| Files with `MediaServerGate.silo` | **28** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Live home / library / Discover / detail seed | Speak **`KyroMediaItem`** (Skyline, Marquee, EpisodeThumbCard, Route, AppRouter) |
| Catalog page decode | **`APIv2CatalogPage.items: [SiloWireCatalogItem]`** |
| Deleted | `SectionItem(kyro:)` bridge; Skyline `SectionItem` callback wraps; SiloWire snake_case CodingKeys (broken under `convertFromSnakeCase`) |
| Kept transitional | UI `BrowseItem` (WatchParty confirmation / BoxSet / Favorites); cold `SectionItem` / `SectionsResponse` / `ResolvedSection` / `APIv2*SectionsRead`; cold `CatalogResponse` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~88% of tvOS app Swift lines. Round 33 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (screens remain
`silo_derived`; SiloWire CodingKeys cleanup shrank jon_original line count).
Live edges no longer re-wrap Kyro→SectionItem. Branding is **not** counted as
clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `TVSkylineSectionFeed` | Callbacks / marquee speak `KyroMediaItem` |
| `TVMarqueeContent` / `TVContinueWatchingPlaybackMetadataStore.load` | `KyroMediaItem` |
| `EpisodeThumbCard` / `MediaRow` thumbnail | `KyroMediaItem` |
| `Route` / `TVItemDetailRouteSeed` / `AppRouter.presentContinueWatchingDetail` | Native Kyro path |
| `APIv2CatalogPage` | Decodes `[SiloWireCatalogItem]` (OpenAPI via Jon wire) |
| `KyroMediaItem` | `backdropIsEpisodeStill`, `pendingTranslationLanguage`, `machineTranslatedFields` |
| `SiloWireModels` | CamelCase CodingKeys for `convertFromSnakeCase` (fixes Round 32 decode bug) |
| Deleted | `SectionItem(kyro:)`; `HomeDismissal` SectionItem overloads |
| WatchParty | Episode choice + Skyline open from Kyro; confirmation still `BrowseItem` |
| Tests | Marquee / route / search episode / visibility speak Kyro / SiloWire |

### Build evidence (Round 33)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Pushed** `grok/standalone-app-experiment` → `062828b6`; cloud “Grok unsigned build” expected — not blocked on |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |
| Disk | ~7.1 GiB free on Data volume after round (no DerivedData created) |

### Next rewrite slices

1. Finish WatchParty / BoxSet / Favorites / SimilarRail off `BrowseItem`;
   delete `BrowseItem` / `SectionItem` / cold `SectionsResponse` /
   `ResolvedSection` / `APIv2*SectionsRead` once cold `APIv2Client`
   home/library tests use SiloWire; shrink cold `CatalogResponse`.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 32 — Live shelves SiloWire → Kyro; delete `getSectionsResponse`

### Inventory (measured at HEAD `00a36782`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **967** (unchanged vs Round 31) |
| Total lines | **306,746** (+56 vs Round 31) |
| **silo_derived** | **862 files / 270,362 lines (88.1%)** |
| **jon_original** | **105 files / 36,384 lines (11.9%)** |
| Round 32 HEAD | `00a36782` (shelves SiloWire→Kyro); docs tip `32e91113` |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `SILO_TV_DISPLAY_NAME` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 26,595 lines** (+6 comments/cold provenance notes; live `getSectionsResponse` deleted; cold `SectionsResponse` / `APIv2LibrarySectionsRead` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Home / library / Discover | Transport/adapter speak **`SiloWireHomeSectionsResponse` / `KyroHomeRow` / `KyroLibrarySectionsPage`** |
| Deleted | Live `getSectionsResponse` (SectionsResponse decode path) |
| Kept transitional | UI `BrowseItem` / `SectionItem`; cold `SectionsResponse` / `ResolvedSection` / `APIv2HomeSectionsRead` / `APIv2LibrarySectionsRead`; cold `APIv2Catalog*` / `CatalogResponse`; wire `BrowseItem` on `APIv2CatalogPage` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~88% of tvOS app Swift lines. Round 32 does **not** claim “not a fork” or
license clearance. Path-based derived % ticked slightly (Jon-owned adapter grew);
live Home/library/Discover no longer decode app-tree `SectionsResponse`. Branding
is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `SiloWireCatalogItem` | Artwork via `@ArtworkURL`; logo / still / showStatus / episode-still / translation fields for shelf parity |
| `SiloDomainMapping.homeRow(from: SiloWireHomeSection)` | Maps + strips unsupported library types (ebook/manga/…) |
| `homeSectionsDocument` | Returns `SiloWireHomeSectionsResponse` (artwork-sized) |
| `librarySectionsDocument` | Returns `KyroLibrarySectionsPage` (map at transport) |
| `recommendationsDiscover` | Returns `[KyroHomeRow]`; `APIv2DiscoverRow.items` are `SiloWireCatalogItem` |
| Deleted | `SiloWireHTTP.getSectionsResponse` |
| Tests | Discover + library visibility stripping speak Kyro / SiloWire |
| Left transitional | UI `BrowseItem` / `SectionItem` (Route/Marquee/WatchParty); cold `SectionsResponse` for `APIv2Client` |

### Build evidence (Round 32)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Pushed** `grok/standalone-app-experiment` → `32e91113`; cloud “Grok unsigned build” expected — not blocked on |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Migrate Route / Skyline / Marquee / WatchParty off `SectionItem` /
   `BrowseItem` onto `KyroMediaItem`, then delete those wire cards; delete cold
   `SectionsResponse` / `ResolvedSection` / `APIv2*SectionsRead` once cold
   `APIv2Client` home/library tests use SiloWire; shrink cold `APIv2Catalog*` /
   `CatalogResponse` / `APIv2CatalogPage` `BrowseItem` decode via
   `SiloWireCatalogItem`.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 31 — Delete `CatalogListPage`; collection items → `KyroCatalogDocument`

### Inventory (measured at HEAD `f12166e7`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **967** (unchanged vs Round 30) |
| Total lines | **306,690** (−3 vs Round 30) |
| **silo_derived** | **862 files / 270,356 lines (88.2%)** |
| **jon_original** | **105 files / 36,334 lines (11.8%)** |
| Round 31 HEAD | `f12166e7` (delete CatalogListPage; collection Kyro document); docs tip `1d2a907b` |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `SILO_TV_DISPLAY_NAME` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 26,589 lines** (−16; deleted app-tree `CatalogListPage` + `CatalogResponse(catalogPage:)`; cold `APIv2Catalog*` / `BrowseItem` decode kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Catalog list pages | Transport returns **`KyroCatalogListPage`** (maps `APIv2CatalogResult` at fetch) |
| Collection items | Gate/cache/UI speak **`KyroCatalogDocument`** / `[KyroMediaItem]` |
| Deleted | App-tree `struct CatalogListPage`; `CatalogResponse(catalogPage:)` |
| Kept transitional | Wire `BrowseItem` / `SectionItem` / `SectionsResponse` / cold `CatalogResponse` (cold `APIv2Client` personal cards); cold OpenAPI `APIv2Catalog*` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~88% of tvOS app Swift lines. Round 31 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (screens remain
classified `silo_derived`); app-tree `CatalogListPage` deleted and replaced by
Jon-owned `KyroCatalogListPage` mapping from OpenAPI inside transport. Branding
is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `SiloCatalogTransport.fetchCatalogPage` | Returns `KyroCatalogListPage` via `SiloDomainMapping.catalogListPage(from:startsOver:)` |
| Adapter / gate | Pass-through Kyro catalog pages; no double map |
| `collectionItemsDocument` | Returns `KyroCatalogDocument` (paged Kyro cards) |
| `CollectionDetailView` | Stores/caches `[KyroMediaItem]` / `KyroCatalogDocument` |
| Deleted | `struct CatalogListPage`; unused `CatalogResponse(catalogPage:)` |
| Tests | Catalog paging / artwork sizing / browse helpers speak Kyro pages |
| Left transitional | Wire `BrowseItem` on `APIv2CatalogPage`; `SectionItem` / `SectionsResponse`; cold `CatalogResponse` + `APIv2Catalog*` |

### Build evidence (Round 31)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Pushed** `grok/standalone-app-experiment` → `1d2a907b`; cloud “Grok unsigned build” expected — not blocked on |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Migrate or delete transitional wire cards (`BrowseItem` / `SectionItem` /
   `SectionsResponse`) when Route/Skyline/Marquee/WatchParty fully speak Kyro;
   shrink cold `APIv2Catalog*` / cold `CatalogResponse` once transport owns
   decode without app-tree card DTOs (decode via `SiloWireCatalogItem`).
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 30 — Card `KyroTechOverlay`; `KyroAudioTrackSignature`

### Inventory (measured at HEAD `83f20048`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **967** (unchanged vs Round 29) |
| Total lines | **306,693** (−63 vs Round 29) |
| **silo_derived** | **862 files / 270,372 lines (88.2%)** |
| **jon_original** | **105 files / 36,321 lines (11.8%)** |
| Round 30 HEAD | `83f20048` (card KyroTechOverlay + KyroAudioTrackSignature); docs tip `e5f04fe1` |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 26,605 lines** (−67; deleted app-tree `OverlaySummary` + `AudioTrackSignature`; cold `APIv2Catalog*` kept; transitional `BrowseItem` / `SectionItem` remain) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Card overlay ownership | **`KyroTechOverlay`** on `BrowseItem` / `SectionItem` (same type as detail / `KyroMediaItem.overlay`) |
| Audio pref signature | **`KyroAudioTrackSignature`** in `MediaServer/KyroDetailNests.swift` (wire key `default`) |
| Deleted | App-tree `OverlaySummary`; `AudioTrackSignature` in `PlaybackPrefsModels` |
| Kept transitional | Wire `BrowseItem` / `SectionItem` / `SectionsResponse` / `CatalogListPage` cards; cold OpenAPI `APIv2Catalog*`; adapter `SiloWireOverlaySummary` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~88% of tvOS app Swift lines. Round 30 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (screens remain
classified `silo_derived` even when cards store `KyroTechOverlay`); ~67
Networking lines of Silo-derived overlay/audio-signature definitions deleted
and replaced by Jon-owned `MediaServer` types. Branding is **not** counted as
clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `BrowseItem` / `SectionItem` | `overlaySummary` typed as `KyroTechOverlay?`; `SectionItem(kyro:)` assigns `item.overlay` directly |
| `KyroAudioTrackSignature` | Clean-room audio-pref signature (OpenAPI field semantics; explicit `default` CodingKey) |
| `OverlayExtractors` | Protocol + card path use `KyroTechOverlay` only (deleted dual `OverlaySummary` apply path) |
| `SiloDomainMapping` | Card → Kyro uses stored `KyroTechOverlay`; deleted `techOverlay(from: OverlaySummary?)` |
| Track prefs / persistence / tests | Speak `KyroAudioTrackSignature` |
| Deleted | `struct OverlaySummary`; `struct AudioTrackSignature` |
| Left transitional | Wire card DTOs (`BrowseItem` / `SectionItem`); cold `APIv2Catalog*`; adapter `SiloWireOverlaySummary` |

### Build evidence (Round 30)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Pushed** `grok/standalone-app-experiment` → `e5f04fe1` (allowlist now accepts `grok/**`); cloud “Grok unsigned build” expected — not blocked on |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Shrink / delete cold `APIv2Catalog*` once transport owns decode without
   app-tree projection helpers; migrate or delete transitional wire cards
   (`BrowseItem` / `SectionItem` / `SectionsResponse` / `CatalogListPage`)
   when Home/Browse/WatchParty fully speak Kyro at those edges.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 29 — Person / audiobook / video / extra / subtitle-signature nests

### Inventory (measured at HEAD `f654dc02`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **967** (unchanged vs Round 28; nests appended to `KyroDetailNests.swift`) |
| Total lines | **306,756** (+121 vs Round 28) |
| **silo_derived** | **862 files / 270,457 lines (88.2%)** |
| **jon_original** | **105 files / 36,299 lines (11.8%)** |
| Round 29 HEAD | `f654dc02` (person/audiobook/video/extra/subtitle-signature nests); docs tip `53e2b5f6` |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 26,672 lines** (−314; cold `APIv2Catalog*` OpenAPI DTOs kept; app-tree Person/audiobook/video/extra/subtitle-signature deleted; card `OverlaySummary` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Nest ownership | **`KyroPerson`** / **`KyroItemVideo`** / **`KyroItemExtra`** / **`KyroSubtitleTrackSignature`** / **`KyroAudiobook*`** in `MediaServer/KyroDetailNests.swift`; detail overlay uses existing **`KyroTechOverlay`** |
| Deleted | App-tree `Person` / `ItemVideo` / `ItemExtra` / `AudiobookDetail` (+ related) / `SubtitleTrackSignature`; matching `APIv2CatalogReadProjection` extensions |
| Kept transitional | Card-level `OverlaySummary` on `BrowseItem` / `SectionItem`; cold OpenAPI `APIv2CatalogRead.*` wire DTOs; `AudioTrackSignature` prefs wire |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~88% of tvOS app Swift lines. Round 29 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (Detail/Player/
Search screens remain classified `silo_derived` even when they store Kyro
nests); ~314 Networking lines of Silo-derived nest definitions / projections
deleted and replaced by Jon-owned `MediaServer` + adapter mapping from OpenAPI.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `MediaServer/KyroDetailNests.swift` | Clean-room person, item video/extra, subtitle-track signature, audiobook nest cluster (OpenAPI field semantics; Codable compatible with prior caches) |
| `SiloDomainMapping` | OpenAPI `Person` / `ItemVideoInfo` / `ItemExtraInfo` / `WatchSubtitleSignature` / `AudiobookDetailExtension` / `CatalogItemOverlay` → Kyro (no app-tree projection inits) |
| `KyroItemDetail` / `KyroWatchDetail` | Store Kyro nests; detail `overlaySummary` typed as `KyroTechOverlay` |
| Gate / Search / Person / Trailer / Player / prefs | Call sites speak `KyroPerson` / `KyroItemVideo` / `KyroItemExtra` / `KyroSubtitleTrackSignature` / `KyroAudiobook*` |
| `OverlayExtractors` | Dedicated `from(KyroItemDetail)` applying `KyroTechOverlay` |
| Deleted | Silo structs in `Networking/Models.swift` + `SubtitleTrackSignature` in `PlaybackPrefsModels`; nest-cluster extensions in `APIv2CatalogReadProjection` |
| Left transitional | Card `OverlaySummary`; cold `APIv2Catalog*`; `AudioTrackSignature` |

### Build evidence (Round 29)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Blocked** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local through tip docs; cloud “Grok unsigned build” not triggered until allowlist includes `grok/**` |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Shrink cold `APIv2Catalog*` once transport owns decode without app-tree
   projection helpers; replace card-level `OverlaySummary` on
   `BrowseItem` / `SectionItem` (or delete those wire card DTOs when Home/
   Browse fully speak Kyro); migrate `AudioTrackSignature` if practical.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 28 — Cast/crew / user-data / episode-file / subtitle-info nests

### Inventory (measured at HEAD `d5a75309`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **967** (+1 vs Round 27; `KyroDetailNests.swift`) |
| Total lines | **306,635** (+56 vs Round 27) |
| **silo_derived** | **862 files / 270,735 lines (88.3%)** |
| **jon_original** | **105 files / 35,900 lines (11.7%)** |
| Round 28 HEAD | `d5a75309` (Kyro detail nests); docs tip `d3ba48f8` |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 26,986 lines** (−178; cold `APIv2Catalog*` OpenAPI DTOs kept; app-tree cast/crew/user-data/episode-file/subtitle-info deleted) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Detail nest ownership | **`KyroCastMember`** / **`KyroCrewMember`** / **`KyroSeasonUserData`** / **`KyroLeafItemUserData`** / **`KyroEpisodeFile`** / **`KyroSubtitleInfoBasic`** in `MediaServer/KyroDetailNests.swift` |
| Deleted | App-tree `CastMember` / `CrewMember` / `SeasonUserData` / `LeafItemUserData` / `EpisodeFile` / `SubtitleInfoBasic`; matching `APIv2CatalogReadProjection` extensions |
| Kept transitional | `Person`, audiobook nest, `OverlaySummary`, `ItemVideo` / `ItemExtra`, `SubtitleTrackSignature` projection; cold OpenAPI `APIv2CatalogRead.*` wire DTOs |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~88% of tvOS app Swift lines. Round 28 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (Detail/Player/
Downloads screens remain classified `silo_derived` even when they store Kyro
nests); ~178 Networking lines of Silo-derived nest definitions / projections
deleted and replaced by Jon-owned `MediaServer` + adapter mapping from OpenAPI.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `MediaServer/KyroDetailNests.swift` | Clean-room cast/crew, season+leaf user-data, episode-file summary, subtitle-info (OpenAPI field semantics; Codable compatible with prior caches) |
| `SiloDomainMapping` | OpenAPI `CastCredit` / `CrewCredit` / `WatchRollup` / `EpisodeFile` / `SubtitleInfo` → Kyro (no app-tree projection inits) |
| `KyroItemDetail` / `KyroWatchDetail` / `KyroSeasonSummary` / `KyroEpisode` | Store Kyro nests |
| Detail / Search / tests | Call sites speak `KyroCastMember` / `KyroLeafItemUserData` / … |
| XcodeGen | Regenerated `Kyro.xcodeproj` (registers `KyroDetailNests` + Round 27 `KyroFileModels`) |
| Deleted | Silo structs in `Networking/Models.swift`; nest-cluster extensions in `APIv2CatalogReadProjection` |
| Left transitional | `Person`, audiobook / overlay / `ItemVideo` / `ItemExtra`; cold `APIv2Catalog*` |

### Build evidence (Round 28)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | Attempted each round; prior rounds blocked by `git-push-guard` allowlist (`main` only for `jmargocubs/kyro-tvos`). Re-attempt this tip. |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Replace remaining nested Silo DTOs on Kyro models (`Person`,
   audiobook nest, `OverlaySummary`, `ItemVideo` / `ItemExtra`, shrink
   `SubtitleTrackSignature` projection) with Kyro-owned nests; shrink cold
   `APIv2Catalog*` once transport owns decode without app-tree projection helpers.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 27 — `KyroFileVersion` cluster; delete Silo `FileVersion` / tracks / markers / variants

### Inventory (measured at HEAD `89820c77`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **966** (+1 vs Round 26; `KyroFileModels.swift`) |
| Total lines | **306,579** (+57 vs Round 26) |
| **silo_derived** | **862 files / 270,913 lines (88.4%)** |
| **jon_original** | **104 files / 35,666 lines (11.6%)** |
| Round 27 HEAD | `89820c77` (Kyro file/track models; delete Silo FileVersion nest; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,164 lines** (−374; cold `APIv2Catalog*` OpenAPI DTOs kept; app-tree FileVersion/tracks deleted) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| File / track ownership | **`KyroFileVersion`** + video/audio/subtitle tracks + chapters + `KyroTimeRange` + playback variants in `MediaServer/KyroFileModels.swift` |
| Deleted | App-tree `FileVersion` / `VideoTrack` / `AudioTrack` / `SubtitleTrack` / `VersionChapter` / `TimeRange` / `PlaybackVariant`·`Part`; matching `APIv2CatalogReadProjection` extensions |
| Kept transitional | Cast/crew, `SeasonUserData`, `LeafItemUserData`, `EpisodeFile`, `SubtitleInfoBasic`, audiobook/overlay nests; cold OpenAPI `APIv2CatalogRead.*` wire DTOs |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~88% of tvOS app Swift lines. Round 27 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (Player/Detail/
Downloads screens remain classified `silo_derived` even when they store
`KyroFileVersion`); ~374 Networking lines of Silo-derived nest definitions /
projections deleted and replaced by Jon-owned `MediaServer` + adapter mapping
from OpenAPI. Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `MediaServer/KyroFileModels.swift` | Clean-room `KyroFileVersion`, tracks, chapters, `KyroTimeRange`, playback variants (OpenAPI field semantics; Codable compatible with offline manifests) |
| `SiloDomainMapping` | OpenAPI `FileVersion` / `WatchFileVersion` / tracks / markers / `PlaybackVariant` → Kyro (no app-tree projection inits) |
| `KyroItemDetail` / `KyroWatchDetail` / Offline | Store and construct Kyro file nests |
| Player / Detail / Downloads / tests | Call sites speak `KyroFileVersion` / `Kyro*Track` / `KyroTimeRange` |
| Deleted | Silo structs in `Networking/Models.swift`; FileVersion-cluster extensions in `APIv2CatalogReadProjection` |
| Left transitional | Cast/crew / user-data / `EpisodeFile` / `SubtitleInfoBasic` / audiobook / overlay; cold `APIv2Catalog*` |

### Build evidence (Round 27)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Blocked** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local through tip docs; cloud “Grok unsigned build” not triggered until allowlist includes `grok/**` |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Replace remaining nested Silo DTOs on Kyro models (`SeasonUserData`,
   `LeafItemUserData`, `EpisodeFile`, cast/crew, `SubtitleInfoBasic`,
   audiobook/overlay, …) with Kyro-owned nests; shrink cold `APIv2Catalog*`
   once transport owns decode without app-tree projection helpers.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 26 — Track-selection on `KyroWatchDetail`; delete wire `Season` / `EpisodeListItem` / `WatchDetail`

### Inventory (measured at HEAD `35a7e02e`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 25) |
| Total lines | **306,522** (−212 vs Round 25) |
| **silo_derived** | **862 files / 271,287 lines (88.5%)** |
| **jon_original** | **103 files / 35,235 lines (11.5%)** |
| Round 26 HEAD | `35a7e02e` (Kyro settlement; delete wire Season/EpisodeListItem/WatchDetail; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,538 lines** (cold `APIv2Catalog*` OpenAPI DTOs + nested `FileVersion`/tracks kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Watch settlement | `TrackSelectionPersistence` + transport settle on **`KyroWatchDetail`** |
| Deleted | App-tree `Season` / `EpisodeListItem` / `WatchDetail` + catalog projection inits |
| Kept wire | OpenAPI `APIv2CatalogRead.Season`·`Episode`·`WatchDetail` (cold decode only); nested Silo DTOs (`FileVersion`, `SeasonUserData`, `EpisodeFile`, …) on Kyro models |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 26 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (screens remain
classified `silo_derived`); ~215 Silo-derived lines deleted from Networking
models/projections. Branding is **not** counted as clean-room ownership
progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `SiloDomainMapping.watchDetail` | OpenAPI `APIv2CatalogRead.WatchDetail` → `KyroWatchDetail` (throws via nested projections) |
| `TrackSelectionPersistence` | `Settlement.applied` / `settledRead` take and return `KyroWatchDetail` |
| `SiloCatalogTransport.watchDetailDocument` | Map OpenAPI → Kyro, then settle on Kyro (no wire app-tree DTO) |
| Cold `APIv2Client.watchDetail` | Returns `KyroWatchDetail` via `SiloDomainMapping` |
| Deleted | `struct Season` / `EpisodeListItem` / `WatchDetail`; `Season(catalog:)` / `EpisodeListItem(catalog:)` / `WatchDetail(v2:)` |
| Tests | Catalog/Metadata/Track/Marker/Buffering fixtures speak Kyro + `SiloDomainMapping` |
| Left transitional | Cold OpenAPI `APIv2Catalog*` nested types; nested Silo DTOs on Kyro models (`FileVersion`, tracks, `SeasonUserData`, …) |

### Build evidence (Round 26)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Blocked** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local through tip docs; cloud “Grok unsigned build” not triggered until allowlist includes `grok/**` |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Replace nested Silo DTOs on Kyro models (`FileVersion`, tracks, markers,
   `SeasonUserData`, `EpisodeFile`, cast/crew, …) with Kyro-owned nested
   models where practical; shrink cold `APIv2Catalog*` surface once transport
   owns decode without app-tree projection helpers.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 25 — Seasons / episodes / watch → Kyro pages; delete `SeasonsResponse` / `EpisodesResponse`

### Inventory (measured at HEAD `a241ba3f`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 24) |
| Total lines | **306,734** (+357 vs Round 24) |
| **silo_derived** | **862 files / 271,502 lines (88.5%)** |
| **jon_original** | **103 files / 35,232 lines (11.5%)** |
| Round 25 HEAD | `a241ba3f` (seasons/episodes/watch Kyro; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,753 lines** (cold `APIv2Catalog*` / wire `Season`·`EpisodeListItem`·`WatchDetail` kept for settlement + projection tests) |
| Files with `MediaServerGate.silo` | **28** |
| Literal `MediaServerGate.silo.` call sites | **65** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Seasons / episodes | Transport/pool/cache/Detail/Player speak **`KyroSeasonsPage` / `KyroEpisodesPage`** |
| Watch | App-facing document **`KyroWatchDetail`**; wire `WatchDetail` only inside adapter settlement + cold `APIv2Client` |
| Deleted | `SeasonsResponse` / `EpisodesResponse` |
| Kept wire | `Season` / `EpisodeListItem` (+ catalog inits) for cold projection tests; nested DTOs; wire `WatchDetail` for `TrackSelectionPersistence` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 25 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (Detail/Player
screens remain classified `silo_derived`); Jon-owned models/adapter grew.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `KyroSeasonSummary` / `KyroEpisode` | Enriched to full OpenAPI season/episode fields (nested `SeasonUserData` / `LeafItemUserData` / `EpisodeFile` transitional) |
| `KyroSeasonsPage` / `KyroEpisodesPage` | Cache/pool documents; resume/sort helpers on Kyro arrays |
| `KyroWatchDetail` | Expanded playback document; `KyroItemDetail.applyingPlaybackMetadata` takes Kyro |
| `SiloDomainMapping` | OpenAPI season/episode → Kyro; settled wire watch → Kyro |
| `SiloCatalogTransport` | `seasonsDocument` / `episodesDocument` / `watchDetailDocument` return Kyro |
| Pool / gate / client / adapter | Seasons/episodes/watch documents are Kyro |
| Detail / TV / marquee / WatchParty / Downloads | Store and fetch Kyro seasons/episodes/watch |
| Player | `PreparedPlayback` / session bridge / next-up on `KyroWatchDetail` / `KyroEpisode` |
| Deleted | `SeasonsResponse` / `EpisodesResponse` |
| Left transitional | Wire `Season` / `EpisodeListItem` / `WatchDetail`; cold `APIv2Catalog*`; nested Silo DTOs on Kyro models; track-selection settlement still mutates wire `WatchDetail` inside adapter |

### Build evidence (Round 25)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Blocked** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local through tip docs; cloud “Grok unsigned build” not triggered until allowlist includes `grok/**` |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Delete wire `Season` / `EpisodeListItem` once cold projection tests map via
   `SiloDomainMapping` only; move track-selection settlement onto
   `KyroWatchDetail` and delete app-tree `WatchDetail`; shrink cold
   `APIv2Catalog*` / replace nested Silo DTOs on Kyro models where practical.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback session / Live TV (beyond watch document).
4. `SiloControl*` / Bonjour.

---

## Round 24 — OpenAPI `CatalogItemDetail` → `KyroItemDetail`; delete wire `ItemDetail`

### Inventory (measured at HEAD `573b108b`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 23) |
| Total lines | **306,377** (−194 vs Round 23) |
| **silo_derived** | **862 files / 271,495 lines (88.6%)** |
| **jon_original** | **103 files / 34,882 lines (11.4%)** |
| Round 24 HEAD | `573b108b` (OpenAPI→Kyro map; delete wire ItemDetail; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,739 lines** (cold `APIv2Catalog*` / seasons·episodes·watch projections / nested DTOs kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Catalog item detail | Transport returns **`KyroItemDetail`**; maps `APIv2CatalogRead.CatalogItemDetail` in adapter |
| Deleted | App-tree wire `ItemDetail` struct; `ItemDetail(catalog:)`; Overlay/DisplayRating `ItemDetail` extensions |
| Kept wire | Nested Silo DTOs on `KyroItemDetail` (`FileVersion`, cast/crew, …); cold `APIv2Catalog*` + season/episode/watch projections |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 24 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (screens remain classified
`silo_derived`). Catalog item-detail no longer has an app-tree wire
`ItemDetail` document; OpenAPI maps to Kyro inside the adapter. Branding is
**not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `SiloDomainMapping.itemDetail` | `APIv2CatalogRead.CatalogItemDetail` → `KyroItemDetail` (throws on unsupported legacy IDs) |
| `SiloCatalogTransport` | `itemDetailDocument` returns `KyroItemDetail` |
| Adapter / MetadataRequestPool | Single map at transport; no double map |
| Deleted | `struct ItemDetail` + helpers; `extension ItemDetail` in `APIv2CatalogReadProjection`; Overlay/DisplayRating wire extensions |
| Tests | Catalog/projection/cache fixtures speak `KyroItemDetail` / `SiloDomainMapping` |
| Left transitional | Nested Silo DTOs on Kyro detail; cold `APIv2Catalog*` app-tree copies; seasons/episodes/watch still project to Silo response types |

### Build evidence (Round 24)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk; cloud Actions only) |
| Push / cloud build | **Blocked** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local through `3774452c`; cloud “Grok unsigned build” not triggered until allowlist includes `grok/**` |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Shrink cold `APIv2Catalog*` / move remaining OpenAPI wire-only DTOs fully
   into adapter transport (seasons, episodes, watch detail next); replace
   nested Silo DTOs on `KyroItemDetail` with Kyro-owned nested models where
   practical.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 23 — Pool / gate / protocol → `KyroItemDetail`; delete ItemDetail bridges

### Inventory (measured at HEAD `e72621a0`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 22) |
| Total lines | **306,571** (−106 vs Round 22) |
| **silo_derived** | **862 files / 271,692 lines (88.6%)** |
| **jon_original** | **103 files / 34,879 lines (11.4%)** |
| Round 23 HEAD | `e72621a0` (pool/gate/protocol Kyro + bridge deletes; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,927 lines** (wire `ItemDetail` DTO / `CatalogListPage` / `SectionsResponse` / cold `APIv2Client*` kept inside transport) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| MetadataRequestPool `itemDetail` | Returns **`KyroItemDetail`** (maps wire inside flight) |
| Gate / `MediaServerClient` | `itemDetailDocument` → **`KyroItemDetail`**; deleted wire `MediaServerGate.itemDetail` |
| Deleted | Audiobook/WatchParty/`SeriesDetailContext` ItemDetail forward bridges; dead `ItemDetail.applyingPlaybackMetadata` |
| Kept wire | `ItemDetail` decode + `SiloDomainMapping.itemDetail(from:)` inside adapter/transport; Overlay/DisplayRating wire extensions; cold `APIv2Catalog*` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 23 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (screens remain classified
`silo_derived`). App-facing detail reads (pool, gate, protocol) now return
Kyro; wire `ItemDetail` lives only in adapter/transport (+ leftover Overlay
extensions / tests). Branding is **not** counted as clean-room ownership
progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `MediaServerClient` / adapter | `itemDetailDocument` returns `KyroItemDetail`; adapter maps wire |
| `MediaServerGate` | Deleted wire `itemDetail`; `kyroItemDetail` forwards client Kyro |
| `MetadataRequestPool` | Flights store/return `KyroItemDetail` |
| Detail VM / TV marquee / ThemeMusic | Consume pool Kyro directly (no double map) |
| Deleted bridges | `SeriesDetailContext(ItemDetail)`, Audiobook wire inits/`audioParts`, WatchParty wire preview inits |
| Deleted dead helper | `ItemDetail.applyingPlaybackMetadata` / wire `supportsPlaybackMetadata` |
| Left transitional | Wire `ItemDetail` struct + OpenAPI projection in transport; Overlay/DisplayRating extensions; cold `APIv2Catalog*` app-tree copies |

### Build evidence (Round 23)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk low ~9.6 GiB; cloud Actions only) |
| Push / cloud build | **Blocked** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local through `dc0574f5`; cloud “Grok unsigned build” not triggered until push is allowed |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Map OpenAPI `CatalogItemDetail` → `KyroItemDetail` inside adapter without
   app-tree wire `ItemDetail` (then delete `ItemDetail` struct /
   `APIv2CatalogReadProjection` / Overlay+DisplayRating wire extensions);
   shrink cold `APIv2Catalog*` once transport owns wire-only DTOs without
   app-tree copies.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 22 — ResponseCache `itemDetail` → `KyroItemDetail`

### Inventory (measured at HEAD `b53165a9`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 21) |
| Total lines | **306,677** (−104 vs Round 21) |
| **silo_derived** | **862 files / 271,792 lines (88.6%)** |
| **jon_original** | **103 files / 34,885 lines (11.4%)** |
| Round 22 HEAD | `b53165a9` (ResponseCache + Recommendations/CardDescription/Control/marquee/TV warm; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (wire `ItemDetail` DTO / `CatalogListPage` / `SectionsResponse` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| ResponseCache `CacheKey.itemDetail` | Stores **`KyroItemDetail`** (Detail VM / Recommendations / CardDescriptionTranslation / Control / marquee / TV next-up / startup) |
| Deleted | Kyro→`ItemDetail` reverse bridge (`itemDetailDocument` / `ItemDetail(kyro:)`); `DownloadActionButton` wire init |
| Kept wire | `ItemDetail` as MetadataRequestPool / transport / `MediaServerGate.itemDetail` document; Audiobook/WatchParty/`SeriesDetailContext` forward bridges; cold `APIv2Catalog*` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 22 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (screens remain classified
`silo_derived`). Shared detail cache and its warm paths now speak Kyro at the
app boundary; wire `ItemDetail` remains adapter/pool transport. Branding is
**not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| ResponseCache | `CacheKey.itemDetail` get/set `KyroItemDetail` only |
| Detail VM | Hydrate/publish/enrich write Kyro; cast prefetch takes Kyro; trailer + non-pool fetch via `kyroItemDetail()` |
| Recommendations / CardDescriptionTranslation | Warm + translate fetch/apply Kyro |
| Control Now Playing + iOS artwork/offer/NP artwork | Cache + gate Kyro |
| TV marquee / Continue Watching store | Enrichment + ResponseCache Kyro; map pool wire at write |
| TV next-up / neighbor warm / startup series prefetch | Cache Kyro |
| Deleted | Reverse Kyro→`ItemDetail` bridge; DownloadActionButton `ItemDetail` init |
| Left transitional | Wire `ItemDetail` in pool/transport/gate document; Audiobook/WatchParty/`SeriesDetailContext` ItemDetail inits; cold `APIv2Catalog*` |

### Build evidence (Round 22)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk low ~10 GiB; cloud Actions only) |
| Push / cloud build | **Pending** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local through Round 22 docs; cloud “Grok unsigned build” not triggered until push is allowed |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Delete wire `ItemDetail` once MetadataRequestPool / transport / gate
   `itemDetailDocument` return Kyro (or live only inside adapter); remove
   Audiobook/WatchParty/`SeriesDetailContext` ItemDetail forward bridges;
   shrink cold `APIv2Catalog*` once transport owns wire-only DTOs without
   app-tree copies.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 21 — Library sections → `KyroLibrarySectionsPage`; ItemDetail bridges shrink

### Inventory (measured at HEAD `f37701cc`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 20) |
| Total lines | **306,781** (+25 vs Round 20) |
| **silo_derived** | **862 files / 271,815 lines (88.6%)** |
| **jon_original** | **103 files / 34,966 lines (11.4%)** |
| Round 21 HEAD | `f37701cc` (after `3c496651` libraryRows + ItemDetail bridge shrink; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (`ItemDetail` / `CatalogListPage` / wire `SectionsResponse` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Library shelves | Gate/prefetcher `KyroLibrarySectionsPage`; wire `APIv2LibrarySectionsRead` transport/cold only |
| ItemDetail call-site shrink | Control Now Playing, Player artwork/backdrop, Audio, AutoDownload, WatchParty, DownloadActionButton, Letterboxd, deep-link play → `KyroItemDetail` |
| Kept wire/cache | `ItemDetail` ResponseCache + Detail VM + Recommendations cache warm + CardDescriptionTranslation + Control/iOS; cold `APIv2Catalog*` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 21 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (screens/prefetcher remain
classified `silo_derived`). Library shelves and several ItemDetail bridges now
speak Kyro at the UI/gate boundary; cache/transport still hold `ItemDetail`.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `KyroLibrarySectionsPage` | Clean-room rows + auth handle (`MediaServer/`) |
| Gate / client | Deleted `librarySections` / `librarySectionsDocument` returning `APIv2LibrarySectionsRead`; added `libraryRows()` + `kyroItemDetail()` |
| Adapter | Maps wire library sections document → `KyroLibrarySectionsPage` |
| Prefetcher | `SharedFetch<KyroLibrarySectionsPage>`; deleted `fetchLibrarySectionsRead` |
| Control / Player / Audio / Downloads / WatchParty | Call sites use `KyroItemDetail`; thin reverse bridges where needed |
| Left transitional | `ItemDetail` ResponseCache / Detail VM / Recommendations warm / CardDescriptionTranslation / Control/iOS; cold `APIv2Catalog*`; wire `CatalogListPage` / `SectionsResponse` in transport |

### Build evidence (Round 21)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk low ~12 GiB; cloud Actions only) |
| Push / cloud build | **Pending** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local through `830e0057`; cloud “Grok unsigned build” not triggered until push is allowed |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Migrate Detail ResponseCache / Recommendations warm / CardDescriptionTranslation
   / Control/iOS off `ItemDetail` onto `KyroItemDetail` (then delete wire
   `ItemDetail` when unused); shrink cold `APIv2Catalog*` once transport can
   own wire-only DTOs without app-tree copies.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 20 — Gate/prefetcher off `SectionsResponse`; CatalogListPage adapter-only; Player On Deck → Kyro

### Inventory (measured at HEAD `1f2552f1`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 19) |
| Total lines | **306,756** (−41 vs Round 19) |
| **silo_derived** | **862 files / 271,810 lines (88.6%)** |
| **jon_original** | **103 files / 34,946 lines (11.4%)** |
| Round 20 HEAD | `1f2552f1` (after `818f3824` / `15724acc` / Player On Deck; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `KyroXWordmark` / cast **Kyro X TV** (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (`SectionsResponse` + `CatalogListPage` wire DTOs / `ItemDetail` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Home / For You prefetch | `SharedFetch<[KyroHomeRow]>` → `homeRows()` / `recommendationsDiscoverRows()` |
| Library browse UI | `fetchLibraryRows` → `[KyroHomeRow]` (+ wire `auth` handle) |
| Player On Deck | `PlayerOnDeckItem.mediaItem: KyroMediaItem`; resolves from `homeRows()` |
| Gate catalog pages | `KyroCatalogListPage` (map inside adapter; protocol no longer returns `CatalogListPage`) |
| Kept wire-only | `CatalogListPage` + `SectionsResponse` inside `SiloCatalogTransport` / cold `APIv2*`; `APIv2LibrarySectionsRead` for owner auth; `ItemDetail` bridges (Control / Downloads / Player detail fetch) |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 20 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (screens remain classified
`silo_derived`). Home/For You/library UI and Player On Deck no longer take
`SectionsResponse` from the gate/prefetcher; those types remain adapter/wire
only. Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| Gate / `MediaServerClient` | Deleted `homeSections` / `homeSectionsDocument` / `recommendationsDiscover` (`SectionsResponse` returns) |
| Adapter `homeRows()` | Uses artwork-sized `homeSectionsDocument()` then maps to `KyroHomeRow` |
| Catalog protocol | `catalogPageDocument` / `nextCatalogPageDocument` return `KyroCatalogListPage`; `CatalogListPage` stays transport-internal |
| Prefetcher | Single-flight `[KyroHomeRow]`; deleted `fetchHomeSections` / `fetchRecommendations` / `fetchLibrarySections` |
| Library browse / recommended | `fetchLibraryRows` at UI boundary |
| Player On Deck / ContentView debug | `homeRows()` + `KyroMediaItem` |
| Tests | On Deck fixtures map `SectionItem` → Kyro via `SiloDomainMapping` |
| Left transitional | Wire `SectionsResponse` / `CatalogListPage` in transport; `APIv2LibrarySectionsRead`; `ItemDetail` Control/Downloads/Player; cold `APIv2Catalog*` |

### Build evidence (Round 20)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk low; cloud Actions only) |
| Push / cloud build | **Pending** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local; cloud “Grok unsigned build” not triggered until push is allowed |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Shrink / delete cold `APIv2Catalog*` once transport no longer needs them;
   map library `APIv2LibrarySectionsRead` at the adapter (`fetchLibraryRows`
   only); continue shrinking `ItemDetail` bridges (Control / Downloads /
   Player detail fetch / Audio / WatchParty).
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 19 — Catalog grids + LibraryVideoScope → KyroCatalogDocument / KyroHomeRow

### Inventory (measured at HEAD `1767d176`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 18) |
| Total lines | **306,797** |
| **silo_derived** | **862 files / 271,823 lines (88.6%)** |
| **jon_original** | **103 files / 34,974 lines (11.4%)** |
| Round 19 HEAD | `1767d176` (after `8943f5f8` / `cc77ad6f` / `c10eb344` / `7fae7201` / tests; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `AppBrand.name` / cast **Kyro X TV** (source; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (`CatalogListPage` wire DTO / `SectionsResponse` / `ItemDetail` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Catalog grids cache | `KyroCatalogDocument` (browse / history / tvlibrary snapshots) |
| Gate catalog pages | `KyroCatalogListPage` (items mapped at gate; continuation/auth wire handles) |
| LibraryVideoScope | Refill on `KyroHomeRow` / `KyroMediaItem` |
| Person / library collection | Store `[KyroMediaItem]` |
| Kept | `CatalogListPage` inside adapter/transport + client protocol; `SectionsResponse` gate/prefetcher wire returns; `ItemDetail` bridges (Control / Downloads / Player) |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 19 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (screens remain classified
`silo_derived`). Browse/history/library grids and typed shelf refill now speak
Kyro at the UI/cache boundary; `CatalogListPage` remains only as adapter wire.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `KyroCatalogDocument` / `KyroCatalogListPage` | Clean-room cache + live page types in `MediaServer/` |
| Gate | `catalogPage` / `nextCatalogPage` return Kyro list pages (map in `SiloDomainMapping`) |
| Prefetcher / snapshots | Browse first page + TV library grid write `KyroCatalogDocument` |
| Browse / History / TVLibraryGrid | Hydrate + store Kyro catalog documents |
| LibraryVideoScope | `refill` / `refillSections` take `KyroHomeRow` / `KyroMediaItem` |
| Person / collection detail | Filmography + library collection items are `[KyroMediaItem]` |
| My Stuff / Letterboxd / Program art | History + search catalog callers use Kyro pages |
| Tests | Scope / browse cache / snapshot tests seed Kyro documents |
| Left transitional | `CatalogListPage` in `SiloCatalogTransport` + client protocol; cold `APIv2Catalog*`; `SectionsResponse` gate returns; `ItemDetail` bridges |

### Build evidence (Round 19)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 — Mac disk low; cloud Actions only) |
| Push / cloud build | **Pending** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local; cloud “Grok unsigned build” not triggered until push is allowed |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Delete `CatalogListPage` / shrink cold `APIv2Catalog*` once adapter-only
   callers are gone; continue shrinking `ItemDetail` bridges (Control /
   Downloads / Player); retire remaining `SectionsResponse` gate/prefetcher
   returns once wire callers map at the adapter.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 18 — ResponseCache + WatchParty + library shelves → KyroHomeDocument

### Inventory (measured at HEAD `be78ed20`)

Classification unchanged (path / lineage based):

| Class | Rule |
| --- | --- |
| `jon_original` | `Kyro/`, `MediaServer/`, `KyroTheme/`, clean-room `SiloAdapter/` |
| `silo_derived` | Classic Silo Apple trees (`Networking/`, `Screens/`, …) |

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 17) |
| Total lines | **306,740** |
| **silo_derived** | **862 files / 271,822 lines (88.6%)** |
| **jon_original** | **103 files / 34,918 lines (11.4%)** |
| Round 18 HEAD | `be78ed20` (after `aae92d2a` / `930a337a` / `889228d5` / `a84addbf` / library cache; docs follow) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `KyroXWordmark` / cast **Kyro X TV** (source; `SILO_TV_DISPLAY_NAME` = Kyro X; no local build this round) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (`SectionsResponse` wire DTOs / `CatalogListPage` / `ItemDetail` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Home / For You cache | `KyroHomeDocument` in ResponseCache + snapshots |
| Library shelves cache | `KyroHomeDocument` (+ scoped `[KyroHomeRow]` tuples) |
| WatchParty | Shelf builder + Home hydrate on `KyroHomeRow` / `KyroHomeDocument` |
| Kept | `SectionsResponse` as wire/document return from gate/prefetcher; `LibraryVideoScope.refillSections` still `ResolvedSection`; `CatalogListPage`; `ItemDetail` bridges |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 18 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (screens/cache files remain
classified `silo_derived`). Home/For You/library/WatchParty now cache and
render Kyro rows; transport still maps from Silo-shaped section documents.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

| Change | Detail |
| --- | --- |
| `KyroHomeDocument` | Clean-room cache/snapshot document (`rows: [KyroHomeRow]`) |
| Prefetcher | Home / For You / library write `KyroHomeDocument`; artwork warm from Kyro rows |
| Home / Recommendations VMs | Hydrate + optimistic cache mutations on Kyro document |
| WatchParty | Shelves built as `[KyroHomeRow]`; reads Home `KyroHomeDocument` |
| Library browse / Recommended | Cache hydrate + scoped storage on Kyro; refill still wire `ResolvedSection` |
| Deleted | Unused `resolvedSection(from:)`; unused `ResolvedSection` `HomeSectionsMutation` overloads |
| Tests | Home mutation + snapshot tests seed `KyroHomeDocument` |
| Left transitional | Gate/prefetcher still return `SectionsResponse` for wire callers; `CatalogListPage`; `ItemDetail` bridges |

### Build evidence (Round 18)

| Check | Result |
| --- | --- |
| Local `xcodebuild` | **Skipped** (Jon 2026-12-30 evening — Mac disk low; cloud Actions only) |
| Push / cloud build | **Pending** — `git-push-guard` allowlist permits only `main` for `jmargocubs/kyro-tvos` (blocks `grok/**`). Commits local; cloud “Grok unsigned build” not triggered until push is allowed |
| Branding (source) | Display name **Kyro X**; SpringBoard icon **TVAppIcon**; internal `PRODUCT_NAME` `KyroTV` |
| Simulator / IPA / main | **Not run / not done** |

### Next rewrite slices

1. Delete unused `CatalogListPage` / cold `APIv2Catalog*` when callers are gone;
   continue shrinking `ItemDetail` bridges (Control / Downloads / Player);
   retire remaining `SectionsResponse` gate returns once wire callers map at
   the adapter (`LibraryVideoScope.refillSections` still `ResolvedSection`).
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 17 — Skyline + Home/For You row fetches → KyroHomeRow (+ Kyro X branding verify)

### Inventory (measured at HEAD `80e1c3c8`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 16) |
| Total lines | **306,789** |
| **silo_derived** | **862 files / 271,867 lines (88.6%)** |
| **jon_original** | **103 files / 34,922 lines (11.4%)** |
| Round 17 HEAD | `80e1c3c8` (after `91b1dc31` / `4c1d5a21` / VM+prefetcher row fetches) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `KyroXWordmark` / cast **Kyro X TV**; built app `CFBundleDisplayName` **Kyro X**, primary icon **App Icon** from `TVAppIcon` (not ownership progress) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (`SectionsResponse` cache / `CatalogListPage` / `ItemDetail` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Skyline | `TVSkylineSectionFeed.sections: [KyroHomeRow]`; Home / For You / Library pass Kyro directly |
| Prefetcher / VMs | `fetchHomeRows()` / `fetchRecommendationsRows()`; Home + Recommendations prefer Kyro row fetches |
| Kept | `SectionsResponse` cache; WatchParty shelves still `ResolvedSection` at builder (map at feed); `CatalogListPage` / `ItemDetail` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 17 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat. Skyline and Home/For You
fetch boundaries speak `KyroHomeRow`; cache/transport remain Silo-shaped.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 17 semantics (adapted for tvOS Skyline divergences: no
`TVCollectionsRow` port; Live/Radio/Letterboxd rows retained; denser focus
model). Branding already **Kyro X** / `TVAppIcon` (built Info.plist confirmed;
no chrome commit required).

### Build evidence (Round 17)

| Check | Result |
| --- | --- |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` `-jobs 2` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r17-build.log`; HEAD `80e1c3c8`; sequenced after iOS) |
| Built branding | `CFBundleDisplayName` **Kyro X**; `CFBundlePrimaryIcon` **App Icon** (`TVAppIcon` brandassets); internal `CFBundleName` `KyroTV` unchanged |
| DerivedData cleanup | Targeted trash of this build’s Products/Intermediates under Kyro DerivedData |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Migrate Home/For You/library ResponseCache off `SectionsResponse`; migrate
   WatchParty shelves; delete unused catalog transport; continue shrinking
   `ItemDetail` bridges.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 16 — Recommendations / library shelves → KyroHomeRow (+ Kyro X branding verify)

### Inventory (measured at HEAD `424fa55c`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 15) |
| Total lines | **306,777** |
| **silo_derived** | **862 files / 271,855 lines (88.6%)** |
| **jon_original** | **103 files / 34,922 lines (11.4%)** |
| Round 16 HEAD | `424fa55c` (after `76dc1a44` / `5c178b11` / `83c2b5d2` / TVLibraryBrowse) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `KyroXWordmark` / cast **Kyro X TV** (not ownership progress; no branding code change this round) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (`SectionsResponse` / `CatalogListPage` / `ItemDetail` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| For You VM | `RecommendationsViewModel.sections: [KyroHomeRow]`; cache/gate document still `SectionsResponse` |
| Library shelves | `TVLibraryBrowseView` stores `[KyroHomeRow]`; `TVSkylineSectionFeed` still `ResolvedSection` at boundary |
| Kept | `ItemDetail` / `CatalogListPage` / `SectionsResponse` / `TVSkylineSectionFeed` ResolvedSection API |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 16 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat. For You and library browse
store/render via `KyroHomeRow`; transport/cache/skyline remain Silo-shaped.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 16: Kyro not-interested overload; `recommendationsDiscoverRows()`;
Recommendations/For You on `KyroHomeRow`; `TVLibraryBrowseView` Kyro storage with
map only at `TVSkylineSectionFeed`. Branding already **Kyro X** / `TVAppIcon`
(no chrome commit required).

### Build evidence (Round 16)

| Check | Result |
| --- | --- |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` `-jobs 2` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r16-build.log`; HEAD `424fa55c`; sequenced after iOS) |
| DerivedData cleanup | Targeted trash of this build’s Products/Intermediates under Kyro DerivedData |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Prefer `homeRows()` / `recommendationsDiscoverRows()` end-to-end; migrate
   `TVSkylineSectionFeed` off `ResolvedSection`; delete unused catalog
   transport; continue shrinking `ItemDetail` bridges.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 15 — Detail → KyroItemDetail (+ Kyro X branding verify)

### Inventory (measured at HEAD `6bf60560`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (unchanged vs Round 14) |
| Total lines | **306,660** |
| **silo_derived** | **862 files / 271,754 lines (88.6%)** |
| **jon_original** | **103 files / 34,906 lines (11.4%)** |
| Round 15 HEAD | `6bf60560` (after `48a8dd7d` / `25aed7d4` / `70c70e37`) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `KyroXWordmark` / cast **Kyro X TV** (not ownership progress) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (`ItemDetail` / `CatalogListPage` / `SectionsResponse` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Detail VM | `ItemDetailViewModel.detail: KyroItemDetail?`; cache/gate still `ItemDetail` with map at boundary |
| Detail UI | `TVItemDetailView` / movie / series / audiobook Detail on `KyroItemDetail` |
| Kept | `ItemDetail` / `CatalogListPage` / `SectionsResponse` (not deleted this round) |
| Platform absences | No `DetailSeed` / Phone detail surfaces; thinner `ItemDetail` (no parent-art / `userRating` fields vs iOS) |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 15 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (`Screens/Detail*` stay
`silo_derived`). Detail stores/renders `KyroItemDetail`; `ItemDetail` remains
cache/transport/Control/Downloads. Branding is **not** counted as clean-room
ownership progress.

### Clean-room slice landed

Mirrored iOS Round 15: `KyroItemDetail` + bidirectional `ItemDetail` bridges;
ViewModel + Detail UI on Kyro; ResponseCache read/write map at TV next-up /
neighbor prefetch; thin bridges for Downloads / Audio / WatchParty / Series
context. Nested Silo DTOs unchanged. `SiloWireCatalogItemDetail` not expanded.

### Branding (verified, not ownership progress)

| Check | Result |
| --- | --- |
| `SILO_TV_DISPLAY_NAME` / `CFBundleDisplayName` | **Kyro X** (built `KyroTV.app` Info.plist confirmed) |
| SpringBoard icon | `TVAppIcon` brandassets (`CFBundlePrimaryIcon` = App Icon); not `KyroAppIcon` |
| Runtime wordmark | `KyroXWordmark` via `TVKyroWordmarkView` |
| Cast remote fallbacks | **Kyro X TV** |
| Settings chrome | **Kyro X** / **Kyro X TV** as appropriate |
| Internal `PRODUCT_NAME` | `KyroTV` (unchanged) |
| Legacy `KyroAppIcon` | Present in assets but **unused** by `project.yml` |

### Build evidence (Round 15)

| Check | Result |
| --- | --- |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r15-build.log`; sequenced after iOS) |
| DerivedData cleanup | Targeted trash of this build’s Products/Intermediates under Kyro DerivedData |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Migrate Recommendations/Browse library VMs off `SectionsResponse`; prefer
   `MediaServerGate.homeRows()` end-to-end; delete unused catalog transport;
   continue shrinking `ItemDetail` bridges.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 14 — Home → KyroHomeRow (+ branding verify)

### Inventory (measured at HEAD `846be968`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** (+1 vs Round 13; transitional `SectionCollectionCard` helper) |
| Total lines | **306,178** |
| **silo_derived** | **862 files / 271,748 lines (88.8%)** |
| **jon_original** | **103 files / 34,430 lines (11.2%)** |
| Round 14 HEAD | `846be968` (after `cf2ceb28` / `59ebad6c` / `7cae7186` / `ad638416`) |
| Branding | Re-verified **Kyro X** / `TVAppIcon` / `KyroXWordmark` / cast **Kyro X TV** (not ownership progress) |
| `Networking/` still Silo-derived | **102 files / 27,922 lines** (`SectionsResponse` / `CatalogListPage` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |
| Home VM | `HomeViewModel.sections: [KyroHomeRow]`; cache still `SectionsResponse` with map at hydrate/apply |
| Home UI | `SectionRow` / `MediaRow` / `HomeFeed*` / `MacFeaturedHero` on Kyro types |
| Non-Home | Browse / Recommendations / `TVSkylineSectionFeed` map `ResolvedSection`→`KyroHomeRow` at `SectionRow` |
| Kept | `SectionsResponse` / `CatalogListPage` / `ItemDetail` (not deleted this round) |
| Platform absences | No `SectionCatalog*` / `DetailSeed` / `AppLanguage.serverText` (displayTitle = server title); minimal `SectionRowLimit.cards` |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 14 does **not** claim “not a fork” or
license clearance. Path-based derived % is flat (`Screens/*` stay
`silo_derived`). Home stores/renders `KyroHomeRow`; Detail still uses
`ItemDetail`; `CatalogListPage` remains transport. Branding is **not**
counted as clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 14: enrich `KyroHomeRow` + `backdropThumbhash`;
`SiloDomainMapping.homeRow(from:)` / `item(from: SectionItem)` /
`resolvedSection(from:)`; Home dismissal/mutation Kyro overloads; Home UI on
`KyroHomeRow` / `KyroMediaItem`. Prefetcher + Player On Deck map at MediaRow.
Transitional `SectionCollectionCard` type added for collections payload parity
(tvOS Home does not yet render collection poster rows).

### Branding (verified, not ownership progress)

| Check | Result |
| --- | --- |
| `SILO_TV_DISPLAY_NAME` / `CFBundleDisplayName` | **Kyro X** (built `KyroTV.app` Info.plist confirmed) |
| SpringBoard icon | `TVAppIcon` brandassets (`CFBundlePrimaryIcon` = App Icon); not `KyroAppIcon` |
| Runtime wordmark | `KyroXWordmark` |
| Cast remote fallbacks | **Kyro X TV** |
| Settings chrome | **Kyro X** / **Kyro X TV** as appropriate |
| Internal `PRODUCT_NAME` | `KyroTV` (unchanged) |
| Legacy `KyroAppIcon` | Present in assets but **unused** by `project.yml` |

### Build evidence (Round 14)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r14-build.log`; sequenced after iOS) |
| DerivedData cleanup | Targeted trash of Kyro Products/Intermediates after sequenced builds |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Detail → Kyro-native; migrate Recommendations/Browse library VMs off
   `SectionsResponse`; prefer `MediaServerGate.homeRows()` end-to-end; then
   delete unused catalog transport types.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 13 — Catalog grids → KyroMediaItem (+ Kyro X chrome)

### Inventory (measured at HEAD `0cd13cae`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **964** (unchanged vs Round 12) |
| Total lines | **305,759** |
| **silo_derived** | **861 files / 271,509 lines (88.8%)** |
| **jon_original** | **103 files / 34,250 lines (11.2%)** |
| Round 13 HEAD | `0cd13cae` (after `0567496f` / `c57612bf`; branding `357f4bd8`) |
| Branding | **Kyro X** display name + `TVAppIcon` / `KyroXWordmark`; cast-remote fallbacks **Kyro X TV**; legacy unused `KyroAppIcon` kept in assets only |
| `Networking/` still Silo-derived | **101 files / 27,781 lines** (`CatalogListPage` / `BrowseItem` / cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **27** |
| Literal `MediaServerGate.silo.` call sites | **67** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 13 does **not** claim “not a fork” or
license clearance. Path-based derived % is essentially flat (`Screens/*` stay
`silo_derived`). Catalog grids store `KyroMediaItem`; Home/Detail still use
`SectionsResponse` / `ItemDetail`. `CatalogListPage` remains transport.
Branding is **not** counted as clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 13: `KyroMediaItem` catalog card fields +
`SiloDomainMapping`; `CatalogGrid` / `TVCatalogGrid` → `[KyroMediaItem]`;
`BrowseViewModel` / `HistoryViewModel` / `TVLibraryGridViewModel` store Kyro
items and map at `CatalogListPage` boundaries. No `SectionCatalog*` /
`CatalogPositionPager` / `DetailSeed` on this tree (platform absences
preserved). Cast-remote chrome → **Kyro X TV**.

### Branding (verified, not ownership progress)

| Check | Result |
| --- | --- |
| `SILO_TV_DISPLAY_NAME` / `CFBundleDisplayName` | **Kyro X** |
| SpringBoard icon | `TVAppIcon` (not `KyroAppIcon`) |
| Runtime wordmark | `KyroXWordmark` |
| Cast remote fallbacks | **Kyro X TV** |
| Legacy `KyroAppIcon` | Present in assets but **unused** by `project.yml` |

### Build evidence (Round 13)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r13-build.log`; sequenced after iOS) |
| DerivedData cleanup | Targeted trash of Kyro Products/Intermediates after sequenced builds |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Retire transitional `ItemDetail` / `CatalogListPage` / `SectionsResponse`
   when Home/Detail (and remaining Person/Collections VMs) are Kyro-native;
   then delete unused catalog transport types.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 12 — Search Kyro-native + Settings/Requests onto Kyro gate

### Inventory (measured at HEAD `270d4968`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **964** (−2 vs Round 11) |
| Total lines | **305,561** |
| **silo_derived** | **861 files / 271,425 lines (88.8%)** |
| **jon_original** | **103 files / 34,136 lines (11.2%)** |
| Round 12 HEAD | `270d4968` (tvOS NavigationShortcutMutation fix after `2f22aa60` / `34f2f2d2`) |
| Branding | Source already **Kyro X** display name + `TVAppIcon` / `KyroXWordmark` (Round 11); legacy unused `KyroAppIcon` kept in assets only |
| `Networking/` still Silo-derived | **101 files / 27,727 lines** (`SiloAPI.swift` session-only; **Settings/Requests deleted**; cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **24** (−2 vs Round 11) |
| Literal `MediaServerGate.silo.` call sites | **67** (−2 vs Round 11) |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 12 does **not** claim “not a fork” or
license clearance. Search titles are `KyroMediaItem`; Home/Browse/Detail still
use transitional documents. Settings/Requests HTTP is clean-room transport.
Login / `TokenStore` / `HTTPClient` remain Silo-derived. Branding is **not**
counted as clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 12: Search → `KyroMediaItem` + **deleted** `legacyBrowseCard`;
settings/requests OpenAPI via `SiloCatalogTransport` / `SiloWireHTTP`;
**deleted** `SiloAPI+Settings` / `SiloAPI+Requests`. tvOS-only retargets:
`TVProgramArtworkService`, `TVLetterboxdViews`. Added tvOS
`RequestDiscoverLayout` (+ `RequestDiscoverRowRef`) so discover gate matches
iOS wire shape while hub still feeds `RequestCarouselMerge` from `sections`.
Platform diffs retained (home/library sections, household profiles, absent
iOS-only stores).

### Branding (verified, not ownership progress)

| Check | Result |
| --- | --- |
| `SILO_TV_DISPLAY_NAME` / `CFBundleDisplayName` | **Kyro X** |
| SpringBoard icon | `TVAppIcon` (not `KyroAppIcon`) |
| Runtime wordmark | `KyroXWordmark` / `TVKyroWordmarkView` |
| Legacy `KyroAppIcon` | Present in `KyroBrand.xcassets` but **unused** by `project.yml` |

### Build evidence (Round 12)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r12c-build.log`) |
| DerivedData cleanup | Targeted reclaim after sequenced iOS→tvOS builds |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Retire transitional `ItemDetail` / `CatalogListPage` / `SectionsResponse`
   when Browse/Detail/Home UI is Kyro-native; shrink cold `APIv2Catalog*`.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 11 — remaining SiloAPI.swift facades onto Kyro gate (+ Kyro X docs)

### Inventory (measured at HEAD `c06fe027`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **966** |
| Total lines | **304,678** |
| **silo_derived** | **863 files / 271,440 lines (89.1%)** |
| **jon_original** | **103 files / 33,238 lines (10.9%)** |
| Round 11 HEAD | `c06fe027` (after `73a6a405` / `9abe53ca`; branding `0347fe5a`) |
| Branding commit | `0347fe5a` (docs/README/AGENTS display-name honesty; does **not** reduce derived %) |
| `Networking/` still Silo-derived | **103 files / 28,031 lines** (`SiloAPI.swift` session-only; Settings/Requests remain; cold `APIv2Client*` kept) |
| Files with `MediaServerGate.silo` | **26** (−6 vs Round 10) |
| Literal `MediaServerGate.silo.` call sites | **69** (−24 vs Round 10 ~93) |
| Files with literal `SiloAPI.shared` | **3** |
| Core `SiloAPI.swift` | **73 lines** (session accessors only) |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 11 does **not** claim “not a fork” or
license clearance. HTTP for migrated ops uses clean-room transport; login /
`TokenStore` / `HTTPClient` remain Silo-derived. Branding is **not** counted as
clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 11: catalog letters/filters, search people/features, ratings
sources, home/image capabilities, currentUser, artworkQuery/isCurrentOwner,
shuffle*, watchTrickplay via `MediaServerGate` + `SiloCatalogTransport` /
`SiloWireHTTP`. **Deleted** those SiloAPI facades. Platform diffs retained
(`homeSectionsDocument` / `librarySectionsDocument` omit `item_limit`;
household profiles omit `maxProfiles`). iOS-only stores
(`RatingSourcesStore`, `SectionRowLimit`) absent on tvOS — gate methods live
for parity.

### Branding (parallel, not ownership progress)

| Change | Detail |
| --- | --- |
| README / AGENTS / standalone docs | User-facing display name → **Kyro X** (not plain “Kyro”) |
| DownloadsActivity Info.plist | **Kyro X Downloads** |
| KyroBrand assets README | Documents active `KyroXAppIcon` / `TVAppIcon` vs legacy unused `KyroAppIcon` |
| Built product | `CFBundleDisplayName` **Kyro X**; `CFBundleName` / module remain `KyroTV` |
| Active icons | `TVAppIcon` (tvOS), `KyroXAppIcon` (iOS chrome where applicable) |

### Build evidence (Round 11)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r11-facades-build.log`) |
| DerivedData cleanup | Targeted reclaim after sequenced iOS→tvOS builds |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Retire transitional `ItemDetail` / `CatalogListPage` / `legacyBrowseCard` /
   `SectionsResponse` when UI is Kyro-native; shrink cold `APIv2Catalog*` /
   `APIv2Client+Collections`.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.
5. Remaining SiloAPI extensions: `SiloAPI+Settings`, `SiloAPI+Requests`.

---

## Round 10 — detail/discovery facades + refreshPerson onto Kyro gate

### Inventory (measured at HEAD `574d6ab5`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **966** |
| Total lines | **304,273** |
| **silo_derived** | **863 files / 271,595 lines (89.3%)** |
| **jon_original** | **103 files / 32,678 lines (10.7%)** |
| Round 10 HEAD | `574d6ab5` (branding after `7323d4a3` / `a086c69b`) |
| Branding commit | `574d6ab5` (device identity / usage; does **not** reduce derived %) |
| `Networking/` still Silo-derived | **103 files / 28,182 lines** |
| Files with `MediaServerGate.silo` | **32** (−8 vs Round 9) |
| Literal `MediaServerGate.silo.` call sites | **~93** (−6 vs Round 9 ~99) |
| Files with literal `SiloAPI.shared` | **3** |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 10 does **not** claim “not a fork” or
license clearance. Detail/calendar/discover HTTP uses clean-room transport;
login / `TokenStore` / `HTTPClient` remain Silo-derived. Branding is **not**
counted as clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 10: `refreshPerson`, box sets, trailers refresh, theme
songs capability/playback, recommendations discover, calendar via
`MediaServerGate` + `SiloCatalogTransport` / `SiloWireHTTP`. **Deleted** those
SiloAPI facades. Platform diffs retained (`homeSectionsDocument` /
`librarySectionsDocument` omit `item_limit`; household profiles omit
`maxProfiles`). tvOS has no BoxSet UI / Search box-set path; gate methods are
live for parity. `recommendationsDiscover` omits iOS-only `titleKey` /
`titleArgs` on `ResolvedSection`.

### Branding (parallel, not ownership progress)

| Change | Detail |
| --- | --- |
| Device identity | `AppleDeviceIdentity` client names → **Kyro X …** |
| Local network usage | Info.plist → “Kyro X uses…” |
| Intents | User-facing product strings → Kyro X where applicable |
| Built product | `CFBundleDisplayName` **Kyro X**; `CFBundleName` / module remain `KyroTV` |

### Build evidence (Round 10)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r10-detail-build.log`) |
| DerivedData cleanup | Targeted reclaim after sequenced iOS→tvOS builds |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Retire transitional `ItemDetail` / `CatalogListPage` / `legacyBrowseCard` /
   `SectionsResponse` when UI is Kyro-native; shrink cold `APIv2Catalog*` /
   `APIv2Client+Collections`.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`).
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.
5. Remaining SiloAPI facades (shuffle, ratings, catalogLetters/filters,
   searchPeople, artwork helpers, requests).

---

## Round 9 — household profiles + person onto Kyro gate (+ Kyro X App Icon)

### Inventory (measured at HEAD `15f26eb3`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** |
| Total lines | **303,801** |
| **silo_derived** | **862 files / 271,565 lines (89.4%)** |
| **jon_original** | **103 files / 32,236 lines (10.6%)** |
| Round 9 HEAD | `15f26eb3` (tvOS `maxProfiles` omit after `40ecb37b` / `bd567978`) |
| Branding commit | `61caa200` (TVAppIcon / splash / wordmark; does **not** reduce derived %) |
| `Networking/` still Silo-derived | **102 files / 28,147 lines** |
| Files with `MediaServerGate.silo` | **40** (−1 vs Round 8) |
| Literal `MediaServerGate.silo.` call sites | **~99** (−7 vs Round 8 ~106) |
| Files with literal `SiloAPI.shared` | **3** |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~89% of tvOS app Swift lines. Round 9 does **not** claim “not a fork” or
license clearance. Profile/person HTTP uses clean-room transport; login /
`TokenStore` / `HTTPClient` remain Silo-derived. Branding (Kyro X App Icon /
splash) is **not** counted as clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 9: household profile list/verify/create/update + catalog
person via `MediaServerGate` + `SiloCatalogTransport` / `SiloWireHTTP`.
**Deleted** SiloAPI profile + person wrappers. tvOS `HouseholdProfileList` has
no `maxProfiles` (iOS-only); transport omits that field. Platform diffs for
`homeSectionsDocument` / `librarySectionsDocument` retained.

### Branding (parallel, not ownership progress)

| Change | Detail |
| --- | --- |
| TV App Icon | Regenerated `TVAppIcon.brandassets` Layer0 + Top Shelf from `KyroXAppIcon` |
| Splash a11y | `Loading Kyro X` |
| Wordmark asset | `KyroTVWordmark` pixels → Kyro X wordmark |
| Built product | `CFBundleDisplayName` **Kyro X**; `CFBundleName` remains `KyroTV` |

### Build evidence (Round 9)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r9-profiles-build2.log`; first attempt failed on `maxProfiles`, fixed in `15f26eb3`) |
| DerivedData cleanup | Host policy blocks `rm -rf` this session — reclaim manually |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Retire transitional `ItemDetail` / `CatalogListPage` / `legacyBrowseCard` /
   `SectionsResponse` when UI is Kyro-native; shrink cold `APIv2Catalog*` /
   `APIv2Client+Collections`.
2. Finish auth: login / token refresh (`TokenStore` + `HTTPClient`); `refreshPerson`.
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 8 — collection mutations onto Kyro gate (+ Kyro X wordmark)

### Inventory (measured at HEAD `64676526`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** |
| Total lines | **303,562** |
| **silo_derived** | **862 files / 271,633 lines (89.5%)** |
| **jon_original** | **103 files / 31,929 lines (10.5%)** |
| Round 8 HEAD | `64676526` (transport platform fix after `db96ad7f` / `b37f95b2`) |
| `Networking/` still Silo-derived | **102 files / 28,219 lines** |
| Files with `MediaServerGate.silo` | **41** |
| Literal `MediaServerGate.silo.` call sites | **~106** |
| Files with literal `SiloAPI.shared` | **3** |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~90% of tvOS app Swift lines. Round 8 does **not** claim “not a fork” or
license clearance. Collection mutations use clean-room transport; cold
`APIv2Client+Collections` remains for wire tests. Branding (KyroXWordmark /
usage strings / splash a11y) is **not** counted as clean-room ownership
progress.

### Clean-room slice landed

Mirrored iOS Round 8: capabilities, create/delete/move, group editors via
`MediaServerGate` + `SiloCatalogTransport` / `SiloWireHTTP.collectionExchange`.
**Deleted** SiloAPI collection mutation wrappers. `CollectionsViewModel` no
longer takes `SiloAPI`. Branding: `KyroBrand.wordmarkImageName` →
`KyroXWordmark`; splash a11y **Loading Kyro X**; local-network usage strings
**Kyro X**. Built unsigned `KyroTV.app` `CFBundleDisplayName` verified
**Kyro X** (`CFBundleName` remains `KyroTV`).

### Build evidence (Round 8)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r8-collections-mut-build3.log`) |
| DerivedData cleanup | Host policy blocks `rm -rf` this session — reclaim manually (~26 GiB free after builds) |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Retire transitional `ItemDetail` / `CatalogListPage` / `legacyBrowseCard` /
   `SectionsResponse` when UI is Kyro-native; shrink cold `APIv2Catalog*` /
   `APIv2Client+Collections`.
2. Auth / `TokenStore` / `HTTPClient` clean-room.
3. Playback + Live TV.
4. `SiloControl*` / Bonjour.

---

## Round 7 — collections reads onto Kyro gate (+ Kyro X branding)

### Inventory (measured at HEAD `b74baa4f`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** |
| Total lines | **303,193** |
| **silo_derived** | **862 files / 271,681 lines (89.6%)** |
| **jon_original** | **103 files / 31,512 lines (10.4%)** |
| Round 7 HEAD | `b74baa4f` |
| Branding commit | `fe59ca38` (display/chrome only; does **not** reduce derived %) |
| `Networking/` still Silo-derived | **102 files / 28,265 lines** |
| Files with `MediaServerGate.silo` | **41** |
| Literal `MediaServerGate.silo.` call sites | **~106** (−3 vs Round 6 ~109) |
| Files with literal `SiloAPI.shared` | **3** |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~90% of tvOS app Swift lines. Round 7 does **not** claim “not a fork” or
license clearance. Collections reads use clean-room transport; mutations remain
on SiloAPI. Branding to **Kyro X** is required product chrome and is **not**
counted as clean-room ownership progress.

### Clean-room slice landed

Mirrored iOS Round 7: library Collections tab, personal collections list, and
personal collection items via `MediaServerGate` + `SiloCatalogTransport`.
**Deleted** `SiloAPI.libraryCollections` / `collectionItems` / `collections()`.
Collection mutations + capabilities stay on SiloAPI. No `SettingsBackupRemote`
on this tree. Branding: `SILO_TV_DISPLAY_NAME` / `AppBrand.name` / Info.plist →
**Kyro X**; `KyroXAppIcon` for iOS target in this repo; KyroTV keeps `TVAppIcon`.
Built unsigned `KyroTV.app` `CFBundleDisplayName` verified **Kyro X**.

### Build evidence (Round 7)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r7-collections-build.log`) |
| DerivedData cleanup | Host policy blocks `rm -rf` this session — reclaim manually if disk is tight |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Retire transitional `ItemDetail` / `CatalogListPage` / `legacyBrowseCard` /
   `SectionsResponse` when UI is Kyro-native; shrink cold `APIv2Catalog*`.
2. Collection mutations + `collectionCapabilities` onto clean-room transport.
3. Auth / `TokenStore` / `HTTPClient` clean-room.
4. Playback + Live TV.
5. `SiloControl*` / Bonjour.

---

## Round 6 — browse / item detail / catalog paging / seasons / watch onto Kyro gate

### Inventory (measured at HEAD `08eb696c`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** |
| Total lines | **303,125** |
| **silo_derived** | **862 files / 271,712 lines (89.6%)** |
| **jon_original** | **103 files / 31,413 lines (10.4%)** |
| Round 6 HEAD | `08eb696c` |
| `Networking/` still Silo-derived | **102 files / 28,296 lines** |
| Files with `MediaServerGate.silo` | **40** (−15 vs Round 5) |
| Literal `MediaServerGate.silo.` call sites | **~109** |
| Files with literal `SiloAPI.shared` | **3** |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~90% of tvOS app Swift lines. Round 6 does **not** claim “not a fork” or
license clearance. Browse/Detail still use transitional `ItemDetail` /
`CatalogListPage` documents; fetch is clean-room transport.

### Clean-room slice landed

Mirrored iOS Round 6: catalog paging, item detail, seasons/episodes, library
sections, and watch detail via `MediaServerGate` + `SiloCatalogTransport`.
**Deleted** `SiloAPI.catalogPage` / `nextCatalogPage` / `itemDetail` / `seasons`
/ `episodes` / `watchDetail` / `librarySections`. tvOS keeps simplified
home/library section documents without iOS-only `SectionRowLimit`.
`HTTPRequestIdentity` on tvOS has no `localAccountId` (platform difference).

### Build evidence (Round 6)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r6-catalog-build2.log`) |
| DerivedData cleanup | Attempted; host policy blocked `rm -rf` this session — reclaim manually if disk is tight |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Retire transitional `ItemDetail` / `CatalogListPage` / `legacyBrowseCard` /
   `SectionsResponse` when UI is Kyro-native; shrink cold `APIv2Catalog*`.  
2. Collections tab if still on `.silo`.  
3. Auth / `TokenStore` / `HTTPClient` clean-room.  
4. Playback + Live TV.  
5. `SiloControl*` / Bonjour.

---

## Round 5 — home / libraries / search onto Kyro gate (delete SiloAPI home+libraries)

### Inventory (measured at HEAD `e8ab2f4f`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** |
| Total lines | **302,819** |
| **silo_derived** | **862 files / 271,815 lines (89.8%)** |
| **jon_original** | **103 files / 31,004 lines (10.2%)** |
| Round 5 HEAD | `e8ab2f4f` |
| `Networking/` still Silo-derived | **102 files / 28,398 lines** |
| Files with `MediaServerGate.silo` | **55** |
| Files with literal `SiloAPI.shared` | **3** |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~90% of tvOS app Swift lines. Round 5 does **not** claim “not a fork” or
license clearance. Home still caches `SectionsResponse`; Search titles use
`legacyBrowseCard` until UI is `KyroMediaItem`-native.

### Clean-room slice landed

Mirrored iOS Round 5: Home / libraries / title search fetch via
`MediaServerGate` + `SiloCatalogTransport`. **Deleted** `SiloAPI.homeSections`
and `SiloAPI.libraries`. tvOS home document path uses artwork sizing without
iOS-only `SectionRowLimit` support types.

### Build evidence (Round 5)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r5-catalog-build.log`) |
| DerivedData cleanup | Removed Kyro tvOS `Build/Products` + `Intermediates.noindex` after verify |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Browse / ItemDetail / catalog paging / library sections off `.silo`; delete
   cold `SiloAPI` catalog/detail methods and shrink `APIv2Catalog*`.  
2. Retire `legacyBrowseCard` / transitional `SectionsResponse` when UI is Kyro-native.  
3. Auth / `TokenStore` / `HTTPClient` clean-room.  
4. Playback + Live TV.  
5. `SiloControl*` / Bonjour.

---

## Round 4 — personal lists + similar rails onto Kyro gate (delete cold APIv2)

### Inventory (measured at HEAD `bff7e7cd`)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **965** |
| Total lines | **302,583** |
| **silo_derived** | **862 files / 271,798 lines (89.8%)** |
| **jon_original** | **103 files / 30,785 lines (10.2%)** |
| Round 4 HEAD | `bff7e7cd` |
| `Networking/` still Silo-derived | **102 files / 28,413 lines** (−2 files vs Round 3) |
| Files with `MediaServerGate.silo` | **55** |
| Files with literal `SiloAPI.shared` | (transitional; prefer `MediaServerGate.silo`) |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~90% of tvOS app Swift lines. Round 4 does **not** claim “not a fork” or
license clearance. tvOS Favorites/Watchlist still render `BrowseItem` cards via
a temporary `SiloDomainMapping.legacyBrowseCard` bridge; fetch is clean-room.

### Clean-room slice landed

Same Networking deletions as iOS (`SiloAPI` favorites/watchlist/similar,
`APIv2Client.similarCards`, personal-list read helpers). TV Similar rail and
TVMyStuff shelves call `MediaServerGate` Kyro APIs. Favorites/Watchlist load
through the gate; card UI still uses `BrowseItem` until a later UI rewrite.

### Build evidence (Round 4)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `scheme KyroTV` generic tvOS `CODE_SIGNING_ALLOWED=NO` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r4-personal-build2.log`) |
| DerivedData cleanup | Removed Kyro tvOS `Build/Products` + `Intermediates.noindex` after verify |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Home / libraries / search / detail off `MediaServerGate.silo` onto Kyro domain.  
2. Retire cold `SiloAPI` / `APIv2Catalog*` catalog code; drop `legacyBrowseCard`.  
3. Auth / `TokenStore` / `HTTPClient` clean-room.  
4. Playback + Live TV.  
5. `SiloControl*` / Bonjour.

---

## Round 3 — derived inventory + first clean-room networking slice

### Inventory (measured)

| Metric | Value |
| --- | ---: |
| Swift files under `iosApp/iosApp` | **967** |
| Total lines | **302,433** |
| **silo_derived** | **864 files / 271,856 lines (89.9%)** |
| **jon_original** | **103 files / 30,577 lines (10.1%)** |
| Round 3 HEAD | `54b33397` |
| `Networking/` still Silo-derived | **104 files / 28,542 lines** |
| Jon `Kyro/` tree | **92 files / 28,989 lines** |
| Files with `MediaServerGate.silo` | **58** |
| Files with literal `SiloAPI.shared` | **3** |

**License obligation:** AGPL-3.0-or-later (+ App Store exception) **still applies**
to ~90% of tvOS app Swift lines until replaced. Round 3 does **not** claim
“not a fork” or license clearance.

tvOS has a smaller `Kyro/` tree than iOS, so derived share is higher.

### Clean-room slice landed

Same as iOS: `SiloMediaServerAdapter` catalog/session methods use
`SiloCatalogTransport` (OpenAPI-based) instead of `SiloAPI` / `APIv2Client`.
Files under `iosApp/iosApp/SiloAdapter/` mirrored from the iOS experiment.

### Build evidence (Round 3)

| Check | Result |
| --- | --- |
| `xcodegen generate` | OK — `Kyro.xcodeproj` |
| Unsigned tvOS | **PASS** — `xcodebuild -project Kyro.xcodeproj -scheme KyroTV -destination 'generic/platform=tvOS' -jobs 2 CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build` → `** BUILD SUCCEEDED **` (log `/tmp/kyro-tvos-r3-catalog-build.log`) |
| Simulator / IPA / push / main | **Not run / not done** |

### Next rewrite slices

1. Migrate UI off `MediaServerGate.silo` onto Kyro domain models.  
2. Retire cold `SiloAPI` / `APIv2*` catalog code.  
3. Auth / `TokenStore` / `HTTPClient` clean-room.  
4. Playback + Live TV.  
5. `SiloControl*` / Bonjour.

---

## Historical — Round 2 (cosmetic; not progress toward ownership)

Module/theme renames and `MediaServerGate.silo` routing. Did not reduce
Silo-derived line share meaningfully.
