# Kyro X — tvOS Roadmap

This roadmap records the current checkpoint and owner-approved active work.

## Active phase — cross-platform iCloud restore foundation (approved 2026-12-17)

- Preserve Build 19 and keep this repository tvOS-only; iOS counterpart work
  remains in `../kyro-ios` and is read-only from this checkout.
- Audit found no CloudKit/iCloud entitlement or transport. tvOS Keychain items
  do not sync through iCloud, and the Marquee TV edition has separate bundle,
  App Group, and Keychain identifiers from stable iOS. Do not enable cloud
  traffic until provisioning and Nullsign entitlement preservation are proven.
- A transport-neutral tvOS mirror of the proposed v2 schema now has bounded
  codec, revision/tombstone merge, observed-revision re-add, account/consent
  epoch, strict account-scope gate, and count-backed progress tests. It is not
  wired to app state or onboarding UI; no remote records are read or written.
- Common schema v2 is still provisional. The currently shared record allowlist
  covers only Radio grid preference and Radio Browser favorites. Additional
  owner-requested domains (provider metadata, categories, subscriptions, sports
  preferences, compatible settings, history) require common keys, stable
  identities, consent, and migration/conflict/deletion coverage before syncing.
- Next gates: shared golden fixtures and both platform documents; provisioned
  CloudKit capability for each intended app ID; validate sideload/re-sign
  behavior; then implement account-matched consented restore, truthful
  count-based onboarding, offline-safe import, and continuous sync. Until these
  gates pass, existing local setup/login and phone approval remain unchanged.
- No credentials, tokens, private/server/source/stream URLs, downloads, server-
  owned preferences, artwork, or catalog payloads enter the cloud contract.
- No simulator/device work, archive/IPA, or publication was done in this phase.

## Build 12 — implemented; packaging in progress

- Rank only event-verified Sports feeds; bound startup fallback to three
  candidates and do not silently switch after playback begins.
- Browse loaded Sports schedules by team and league in the existing TV UI.
- Add conservative Radio album-name enrichment with cancellation, cache and
  request pacing; retain station-art fallback and existing audio ownership.
- Preserve the tvOS player, relay, AetherEngine revision, focus graph, catch-up
  behavior, provider configuration and application data identity.
- Historical test/build evidence and remaining limits: `docs/tvos-build12.md`.

## Release follow-up

- Complete private Build 12 archive, IPA integrity and identity checks, then
  privately attach the verified IPA to the active T3 conversation.
- Owner performs the physical checklist in `PHYSICAL-ACCEPTANCE.md` and records
  outcome before any physical-acceptance status is advanced.
- No Build 13 scope is defined here. Do not add features, activate workflows,
  or publish a release under this packaging assignment.
