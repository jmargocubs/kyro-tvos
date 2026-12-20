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
- The Marquee app entitlement file contains only its App Group and Keychain
  access group; the stable tvOS entitlement adds the same local capabilities
  plus User Management on the signed lane. Neither declares CloudKit. The
  unsigned sideload Fastlane lane explicitly sets `CODE_SIGN_ENTITLEMENTS=''`,
  so that lane does not carry CloudKit entitlements. The signing guide says
  third-party re-signing remaps groups and cannot generally grant Apple's User
  Management entitlement. This is concrete evidence that the current sideload
  path cannot be treated as CloudKit-capable; it does not prove whether a
  separately registered, matching CloudKit-enabled signing profile could be
  issued for the shipping app IDs. No profile or account state was inspected.
- Local-network permission is already declared in the tvOS Info.plist, along
  with `_kyrolive._tcp` and existing Silo services. The iOS Info.plist has its
  own usage description and now declares `_kyrosync._tcp` in `NSBonjourServices`.
  The matching tvOS service declaration is still pending implementation of the
  receiver. The proposed Network.framework TCP/Bonjour design does not require
  multicast/broadcast APIs; do not add the multicast entitlement unless
  implementation introduces those APIs.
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

This is deliberately not yet connected to sign-in/onboarding or transport.
The tvOS tree now has a transport-neutral, single-stage progress model and a
SwiftUI presentation component. It reports determinate progress only during
receiving with valid counts; unknown totals stay indeterminate, and preview
mode is explicitly labeled as not transferring data. It does not advance on
timers. Automatic restore, the real pairing flow, cross-platform snapshot
records, conflicts, offline queueing, large-catalog migration, CloudKit
unavailable-entitlement handling, and Nullsign compatibility remain
unimplemented acceptance work.

The pairing-envelope direction is agreed with the iOS lead: separate
`_kyrosync._tcp`, a single-use two-minute session, QR limited to protocol
version/session+nonce, endpoint and TV ephemeral public key; transcript-bound
HKDF-SHA256 and CryptoKit AEAD; directional sequence/replay checks; and
independent short-authentication-string confirmation before transfer, then TV
preview and final commit consent. The revised proposal and synthetic fixture
are now available in the read-only iOS checkout. tvOS verified the checked-in
fixture file digest `ed6bfc5725c8e83b95feacb0846bee9a8de408307ef74559af551293087410b1`
and independently canonicalized it to bytes whose SHA-256 is
`b039c171a7b78f065e99f690d7f2d52b0b69ae1cc6af58dfa5ef3b5f80eff089`. The
tvOS host review checks the closed candidate shape/counts/scopes/order and
decodes both embedded Cloud v2 records through the tvOS contract model. The
The revised iOS proposal separates plaintext hello/hello-ack from AEAD SAS
confirmation and removes sender-authored approval booleans. On 2026-12-18,
tvOS explicitly accepted the proposal after verifying fixture file SHA-256
`ed6bfc5725c8e83b95feacb0846bee9a8de408307ef74559af551293087410b1` and
canonical sorted compact UTF-8 byte-vector SHA-256
`b039c171a7b78f065e99f690d7f2d52b0b69ae1cc6af58dfa5ef3b5f80eff089`. The
acknowledgement includes exact transcript/KDF labels, six-digit SAS derivation
and confirmation binding, AAD direction and network-order UUID bytes, 120-second
QR lease/three failed pre-auth limit, offer summary and chunk completion/hash
rules, and v1 Silo endpoint deferral (`consent=false`, `count=0`, no UI).

The first tvOS-owned implementation batch adds CryptoKit key derivation,
AES-GCM primitives, exact 28-byte AAD headers, a length-prefixed bounded frame
codec, authenticated replay/nonce tracking, SHA-256-checked chunk assembly,
canonical public-only QR generation, monotonic/wall-clock lease checks, and the
three-attempt/single-transfer policy. The tvOS plist now declares
`_kyrosync._tcp`. These pieces are groundwork only: there is not yet a live
Network.framework listener, strict hello state machine, rendered QR/approval
flow, snapshot-v1 decoder/importer, or transactional commit.

## Pairing checkpoint

General → Direct Sync starts a temporary listener only while the pairing
screen is visible. The phone currently closes after SAS confirmation. A
successful check is not an import, remembered pairing, or permission to
transfer. The independent product offer validator rejects mixed/profile
payloads and reconciles canonical bytes, digest, counts, keys and consent
before returning Radio records in memory. It does not write stores.

Run `bash scripts/run-tv-cloud-restore-host-checks.sh --phone-interop --review-direct-snapshot ../kyro-ios/iosApp/Tests/Fixtures/KyroDirectSyncSnapshotV1.json`
from this checkout with the sibling iOS sources present. The 161 assertions
include actual iOS codec interoperability, not Bonjour discovery or device UI.
Before live restore, coordinate the sender, review the offer and final commit
on TV, prove shared profile identity, and test rollback and acknowledgment.

## Earlier foundation verification

- `scripts/run-tv-cloud-restore-host-checks.sh` — 72 pure Swift host
  assertions covering existing Cloud restore rules and Direct Sync crypto,
  AAD/UUID bytes, frame bounds, sequence rejection, chunk integrity, QR
  canonical fields, and lease expiration/attempt/one-use behavior. No CloudKit,
  network, simulator, or device.
- `scripts/run-tv-cloud-restore-host-checks.sh --review-direct-snapshot <iOS fixture>`
  — 112 assertions, including decoding both embedded Cloud v2 records with the
  existing tvOS contract and checking candidate counts/scopes/order. This is
  test-only fixture review, not a production Direct Sync decoder.
- Generic tvOS Release compile with code signing disabled succeeded with the
  new protocol primitives and Bonjour declaration. It produced no archive or
  IPA.
- Source entitlement/config audit only; no credentials/provisioning profiles
  inspected.
- Source/config audit confirms the local-network usage declarations and both
  iOS/tvOS `_kyrosync._tcp` entries but does not establish permission grant
  behavior on device. Apple documents that Bonjour usage requires each service
  type in `NSBonjourServices` and a local-network usage description.
- Apple CloudKit setup documentation requires enabling the iCloud capability,
  selecting the CloudKit service/container, and using the target bundle ID and
  developer team to register/configure it. This repository has not completed
  that developer-account provisioning step. References: [CloudKit setup](https://developer.apple.com/documentation/cloudkit/enabling-cloudkit-in-your-app),
  [local-network privacy / Bonjour](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy).
- The checked-in fixture file and canonical JSON hashes were verified and the
  updated protocol is acknowledged. Interoperability remains unproven until
  matching iOS/tvOS vectors and a full receiver/export implementation are tested.
- No iOS files edited. No archive/IPA, simulator, device, publish, or paid
  service used for this audit.
