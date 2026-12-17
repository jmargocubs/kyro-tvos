# Kyro X tvOS — cross-platform iCloud sync audit

Status: feasibility audit and tvOS-only restore foundation. No CloudKit
container, entitlement, network transport, sync setting, or automatic restore
is enabled. This document does not authorize a release or change Build 19.

## Findings

- The tvOS and iOS source entitlements contain App Group and shared Keychain
  declarations, but no `com.apple.developer.icloud-*` entitlement or CloudKit
  container. App Groups and Keychain access groups are local cross-process
  sharing mechanisms, not cross-device cloud sync.
- Stable source bundle IDs are `com.cubbiestream.kyro` (iOS) and
  `com.cubbiestream.kyro.tvos` (tvOS). Build 19's experimental Marquee TV
  edition uses `com.cubbiestream.kyro.tvos.marquee` and its own App Group and
  Keychain namespace. Do not infer iCloud container or keychain compatibility
  from the shared stable-edition source configuration.
- The app's current Keychain implementation stores local session tokens. It
  does not set `kSecAttrSynchronizable`. Apple's current Security reference
  explicitly says tvOS does not synchronize Keychain items through iCloud,
  even if that attribute is set. Therefore synchronizable Keychain is not a
  supported iPhone-to-tvOS credential transfer mechanism.
- The tvOS client already has local authenticated account/profile selection
  and an explicit phone-assisted device approval flow. That is a manual sign-in
  fallback, not iCloud sync. Server identity currently includes a URL-derived
  local ID and a server-reported identity; neither should independently grant
  restore authority.
- No signing profiles or credentials were inspected. The required CloudKit
  container entitlement, team registration/provisioning, and whether the
  Nullsign re-signing path preserves an iCloud entitlement are unverified.
  CloudKit traffic must remain disabled until those are verified for both
  shipping app IDs and a representative sideloaded build.
- iOS's existing `docs/kyro-development/IOS-ICLOUD-SYNC-DESIGN.md` is an
  unenabled v1 proposal for only a Radio library-grid preference and canonical
  Radio Browser favorites. It deliberately excludes credentials, URLs,
  provider-scoped IPTV state, and history; it has no tvOS scope. The newer
  owner request expands scope, so platforms must agree on a reviewed schema
  version before either starts writing expanded records.

## Safe common-contract direction

The iOS lead has prepared a transport-neutral schema v2 model, and tvOS now
has a local mirror. Its currently coordinated shape is:

- Envelope: `schemaVersion = 2`, `namespaceGeneration: UUID`, tagged `scope`,
  strict canonical key, tagged typed value, `revision: UInt64`, optional
  `observedRevision: UInt64`, and random `writerID: UUID`.
- `scope` is either `{kind:"product"}` or
  `{kind:"profile", serverPrincipal, account, profile}` where all three IDs
  are opaque authenticated UUID strings—not URLs or device-generated IDs.
- v2's first allowlist remains `radio.libraryGrid` (Boolean/reset) and
  `radio.favorite.browser/<canonical-station-UUID>` (membership/reset). The
  owner's larger domain list needs separately reviewed keys/values before it
  can be written; do not encode arbitrary blobs under these keys.
- Merge is per `(generation, scope, key)`: maximum revision wins, equal
  revision tombstone/reset beats live value, exact equal values use stable
  writer UUID ordering, conflicting non-tombstone payloads reject. A favorite
  re-add must carry `observedRevision` equal to the exact tombstone revision
  and advance revision; stale/missing observations reject. Retain tombstones.
  Same account/consent operation epochs fence stale asynchronous completion.
- Decoding/encoding is bounded (20,000 records and 2 MiB) and rejects unknown
  keys/versions, invalid IDs, bad values, mixed namespace generations, and
  malformed conflicts.

Both host suites now include the same inline golden JSON record and
deterministic-ordering case. This checks matching decode shape and intended
array ordering; a cross-target shared fixture file and full bidirectional
codec comparison remain useful hardening. Until the common v2 schema is
recorded in both platform docs and the required CloudKit entitlement/re-sign
path is verified, this remains a transport-neutral, provisional contract:
tvOS must not send or apply remote records.

Proposed staged domains, subject to that common review:

1. Existing low-risk app-owned preference and Radio Browser favorite records.
2. Provider/server connection metadata only after stable identities and a
   separate privacy decision. Never include credentials, tokens, private
   endpoints, source/playlist URLs, stream URLs, or server-owned preferences.
3. Provider-scoped channel favorites/categories, sports preferences, and
   podcast subscription IDs only after stable IDs, migration, conflict,
   deduplication, and deletion rules exist.
4. Listening/viewing history only as a separately consented domain with
   bounded retention and tested delete semantics.

No artwork, catalog records, downloads, or bulk media data should enter the
sync payload. Missing cloud account, entitlement, consent, or network must
preserve local operation and offer skip/retry/manual pairing. First-run UI may
show progress only from actual enumerated/imported record counts; unknown totals
remain indeterminate. Absence from a remote snapshot is not a delete.

## tvOS foundation implemented

`TVCloudRestoreFoundation.swift` mirrors the v2 tags, strict keys/types,
namespace generation, UUID scope checks, revision/tombstone rules,
`observedRevision` for intentional favorite re-add, deterministic record
ordering, sorted JSON keys, bounded codec, and account/consent epoch. The
restore gate allows product scope only with cloud availability and explicit
consent; profile scope additionally requires exact valid scope equality. Its
progress is count-backed and returns no percentage for unknown or inconsistent
counts. No app code calls the model yet.

This is deliberately not yet connected to UI or transport. Showing an
animated checklist before a real restore service exists would fabricate stage
completion. Automatic restore, cross-platform schema records, conflicts,
offline queueing, large-catalog migration, CloudKit unavailable-entitlement
handling, and Nullsign compatibility remain unimplemented acceptance work.

## Verification

- `scripts/run-tv-cloud-restore-host-checks.sh` — 32 pure Swift host
  assertions; no CloudKit, network, simulator, or device.
- Generic tvOS Release compile with code signing disabled succeeded after
  XcodeGen regeneration. It produced no archive or IPA.
- Source entitlement/config audit only; no credentials/provisioning profiles
  inspected.
- No iOS files edited. No archive/IPA, simulator, device, publish, or paid
  service used for this audit.
