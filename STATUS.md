# Kyro X — tvOS Status

Last reconciled: 2026-12-11.

- **Published release (immutable):** Build 16 (`1.0.0/16`, source `770966cb87c6515ae861ea33ac203d8541dd04bf`),
  verified unsigned arm64, minimum tvOS 26.0. Both live Nullsign catalogs and the direct
  download are verified; Builds 15, 14 and 13 remain listed. See [RELEASES.md](RELEASES.md).
- **Local development batch (unpushed, no intermediate IPA):** Cross-sport identity corpus
  (frozen 183 synthetic + 1 sanitized observed across 8 sports, plus 26 held-out doubles/team/soccer
  cases), strict multi-timestamp and cross-sport contradictory-guide vetoes, multilingual replay/connector
  handling, 24h/fixed-zone kickoffs, `WTA/ATP Finals` header matching, soccer `"football"` localization
  with unconditional American-football vetoes, contextual official 3+ letter team abbreviation matching
  on fresh league guides, tennis doubles pair parsing with adversarial negatives, advisory manual-only
  `"Likely match · manual only"` fallback leads with lightweight local ranking, and explicit reversible
  local match confirmation (`TVLocalMatchConfirmationStore` + tvOS event controls). Verified via host
  checks (frozen 71/71 precision, 71/109 recall, 0/74 false autoplay; held-out doubles 8/8 precision,
  0/9 false autoplay; held-out team+soccer 2/2 precision, 0/4 false autoplay; 439/439 radio/social)
  and compile-only generic tvOS Release build.
- **Physical acceptance:** Build 16 still needs the
  [catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending) and
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending) checks on Apple TV.
  No device or simulator was used for this batch.
- **Next:** complete Build 16 Apple TV acceptance, fold any device findings into the next
  consolidated release, and evaluate doubles pair parsing before broadening autoplay.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
