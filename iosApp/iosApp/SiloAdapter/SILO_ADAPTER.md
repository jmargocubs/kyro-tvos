# Silo Adapter (quarantine)

This folder holds **Silo Server–specific** client code for Kyro X.

## Origin and license

Kyro X’s Apple clients were derived from Silo Apple (`Silo-Server/silo-apple`).
Code that still implements Silo’s HTTP, Bonjour, and LAN contracts remains
**Silo-derived** under the repository’s AGPL-3.0-or-later license (and the App
Store exception in `APPSTORE-EXCEPTION.md`). Attribution and license notices
required by that license **must be retained**.

Renaming types or moving files into this folder does **not** erase
derivative-work history. A clean-room rewrite of these adapters (from Silo API
*behavior*, without copying upstream implementation) is the only path to code
that is not Silo-derived.

## What belongs here

- Mapping between Silo `/api/v2` DTOs (`APIv2*`) and Kyro domain models
- Silo Bonjour service types (`_silo._tcp`, `_silopair._tcp`, `_silocast._tcp`)
- Silo peer-control framing (`SiloControl*`, `SiloFrame`) when relocated
- Any unavoidable Silo product assumptions

## What does not belong here

- Kyro product identity, branding, bundle IDs
- Kyro-owned `MediaServerClient` protocol and domain models
  (`iosApp/iosApp/MediaServer/`)
- Jon’s Kyro feature tree (`iosApp/iosApp/Kyro/`)

## Current layout

| File | Role |
| --- | --- |
| `SiloMediaServerAdapter.swift` | `MediaServerClient` adapter over `SiloAPI` |
| `SiloDomainMapping.swift` | APIv2 / legacy model → Kyro domain mapping |

Broader Silo networking still lives under `Networking/` (`SiloAPI.swift`,
`APIv2/`, …) until those files are relocated here in later slices.
