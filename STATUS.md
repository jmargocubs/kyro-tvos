# Kyro X — tvOS Status

Last reconciled: 2026-12-11.

- **Published release (immutable):** Build 16 (`1.0.0/16`, source `770966cb87c6515ae861ea33ac203d8541dd04bf`),
  verified unsigned arm64, minimum tvOS 26.0. Both live Nullsign catalogs and the direct
  download are verified; Builds 15, 14 and 13 remain listed. See [RELEASES.md](RELEASES.md).
- **Local development batch (unpushed, no intermediate IPA):** Cross-sport identity corpus
  (183 synthetic + 1 sanitized observed case across 8 sports), strict multi-timestamp and
  cross-sport contradictory-guide vetoes, multilingual replay/connector handling, 24h/fixed-zone
  kickoffs, `WTA/ATP Finals` header matching, advisory-only fuzzy retrieval evaluation, and
  explicit reversible local match confirmation (`TVLocalMatchConfirmationStore` + tvOS event
  controls). Verified via host checks (0/74 false autoplay, 66/66 precision, 439/439 radio/social)
  and compile-only generic tvOS Release build.
- **Physical acceptance:** Build 16 still needs the
  [catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending) and
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending) checks on Apple TV.
  No device or simulator was used for this batch.
- **Next:** complete Build 16 Apple TV acceptance, fold any device findings into the next
  consolidated release, and evaluate doubles pair parsing before broadening autoplay.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
