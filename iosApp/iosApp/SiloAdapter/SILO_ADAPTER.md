# Silo Adapter (quarantine)

This folder holds **Silo Server–specific** client code for Kyro X.

## Origin and license

Kyro X’s Apple clients were derived from Silo Apple (`Silo-Server/silo-apple`).
Code that still implements Silo’s HTTP via legacy `Networking/SiloAPI` +
`APIv2*` remains **Silo-derived** under AGPL-3.0-or-later (+ App Store
exception). Attribution and license notices **must be retained** until those
files are replaced.

Renaming types or moving files into this folder does **not** erase
derivative-work history.

## Clean-room catalog slice (Round 3)

| File | Role |
| --- | --- |
| `SiloWireModels.swift` | Decoder/encoder shapes for published OpenAPI fields |
| `SiloWireHTTP.swift` | Minimal URLSession `/api/v2` helper (not `HTTPClient`) |
| `SiloCatalogTransport.swift` | Catalog/session reads against OpenAPI routes |
| `SiloDomainMapping.swift` | Wire → `KyroMedia*` mapping |
| `SiloMediaServerAdapter.swift` | `MediaServerClient` using the transport above |

`SiloMediaServerAdapter` catalog methods **do not** call `SiloAPI` /
`APIv2Client`. Favorites, watchlist, similar, Home sections, library lists,
title search, Browse catalog paging, item detail (`KyroItemDetail`),
seasons/episodes, library sections, watch detail, library Collections tab,
personal collections list, personal collection items, personal collection
mutations/capabilities, household profile list/verify/create/update, and
catalog person reads call `MediaServerGate` (clean-room transport;
`KyroFileVersion` / tracks / markers / playback variants / cast/crew /
user-data / episode-file / subtitle-info / person / audiobook /
item-video / item-extra / subtitle-track-signature / detail overlay map
in `SiloDomainMapping`). Card-level `OverlaySummary` on
`BrowseItem` / `SectionItem` remains transitional wire. Other
transitional UI still reaches legacy Silo networking through
`MediaServerGate.silo` → `SiloAPI.shared` (playback, Live TV, downloads,
requests, …).

## What belongs here

- Mapping between Silo `/api/v2` wire JSON and Kyro domain models
- Silo Bonjour service types (`_silo._tcp`, `_silopair._tcp`, `_silocast._tcp`)
- Silo peer-control framing (`SiloControl*`, `SiloFrame`) when relocated
- Any unavoidable Silo product assumptions

## What does not belong here

- Kyro product identity, branding, bundle IDs
- Kyro-owned `MediaServerClient` protocol and domain models
  (`iosApp/iosApp/MediaServer/`)
- Jon’s Kyro feature tree (`iosApp/iosApp/Kyro/`)
