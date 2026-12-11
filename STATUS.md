# Kyro X — tvOS Status

Last reconciled: 2026-12-11.

- **Published release (immutable):** Build 16 (`1.0.0/16`, source `770966cb87c6515ae861ea33ac203d8541dd04bf`),
  verified unsigned arm64, minimum tvOS 26.0. Both live Nullsign catalogs and the direct
  download are verified; Builds 15, 14 and 13 remain listed. See [RELEASES.md](RELEASES.md).
- **Local development batch (unpushed, no intermediate IPA):** Sports Intelligence Engine 2.0
  Batch 1 (`TVSportsIntelligenceEngine.swift`: 50+ canonical sports networks, sport adapters,
  multi-evidence corroboration for summary+broadcaster and tennis both-initials+broadcaster,
  unified ranked manual candidates even when verified feeds exist, 4-way availability states
  `verified`/`uncertain`/`noCandidate`/`unavailable`, and salted reversible `TVProviderPatternStore`
  learned from explicit confirmations only) on top of the hardened cross-sport matcher, doubles pair
  parsing, and local confirmation store. See [docs/tvos-sports-intelligence-v2.md](docs/tvos-sports-intelligence-v2.md).
  Verified via host checks (frozen 71/71 precision, 71/109 recall, 0/74 false autoplay; held-out
  doubles 8/8 precision, 0/9 false autoplay; held-out team+soccer 2/2 precision, 0/4 false autoplay;
  Engine 2.0 event-level v1 `1/9 -> v2 5/9` auto, `0/1` adversarial false autoplay, `9/9` Top-1
  coverage; 439/439 radio/social). Full generic-tvOS `xcodebuild` deferred due to a competing iOS
  Build 24 `xcodebuild` process (PID 16997) running on this 8 GB Mac.
- **Physical acceptance:** Build 16 still needs the
  [catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending) and
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending) checks on Apple TV.
  No device or simulator was used for this batch.
- **Next:** complete Build 16 Apple TV acceptance, fold any device findings into the next
  consolidated release, and evaluate doubles pair parsing before broadening autoplay.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
