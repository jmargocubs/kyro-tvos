# Kyro X — tvOS Status

Last reconciled: 2026-12-17. Branch: `main`. Last code checkpoint: `909805b1`
(tvOS sync contract foundation; status update follows).

- **Latest published release:** Build 19 (`1.0.0/19`, source `11fe8585`),
  unsigned arm64, tvOS 26.0, IPA SHA-256
  `6ff14ef5538cf62205bd2625b0d41015f0600387af21a17935ce3ae31abc43de`.
  It remains untouched. Nullsign publication and Build 18 rollback retention
  were verified in the release record; this task made no package or release.
- **Active owner-approved work:** cross-platform iCloud restore and tvOS
  first-launch onboarding. Audit and the tvOS transport-neutral v2 contract
  mirror are in [the sync audit](docs/tvos-icloud-sync-audit.md). There is no
  CloudKit container/entitlement or transport in source, tvOS Keychain does
  not sync through iCloud, and Nullsign re-signing compatibility is unverified.
  No automatic restore or onboarding UI is wired; current local sign-in and
  phone-assisted approval remain unchanged.
- **Common schema:** iOS/tvOS have coordinated a provisional v2 shape; v1's
  currently shared allowlist is limited to Radio grid preference and canonical
  Radio Browser favorites. Other requested domains require reviewed keys,
  identities, migration, consent, and conflict/deletion tests. No remote data
  is read or written.
- **Verification:** 32 tvOS restore/contract host assertions pass;
  `shellcheck` and `git diff --check` pass. Generic tvOS Release compile with
  signing disabled succeeded after XcodeGen regeneration. No simulator/device,
  archive, IPA, publish, or iOS source edit occurred.
- **Next:** align common schema docs and shared fixtures, verify provisioned
  CloudKit capability and Nullsign entitlement preservation for intended app
  IDs, then implement consented account-matched restore and real count-based
  onboarding. Preserve local/offline startup and keep history separately
  consented.
- Existing untracked `.dev-bridge/` and `iosApp/artifacts/` are preserved.
