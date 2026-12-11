# Kyro X — tvOS Status

Last reconciled: 2026-12-11.

- **Published release (immutable):** Build 16 (`1.0.0/16`, source `770966cb87c6515ae861ea33ac203d8541dd04bf`),
  verified unsigned arm64, minimum tvOS 26.0. Both live Nullsign catalogs and the direct
  download are verified; Builds 15, 14 and 13 remain listed. See [RELEASES.md](RELEASES.md).
- **Local development batch (unpushed, no packaging/publishing):** Sports Intelligence Engine 2.0
  Batches 1–6 (`TVSportsIntelligenceEngine.swift`, `TVSportsExtendedSchedule.swift`,
  `KyroSportsChannelIndex.swift`, `LiveTVService.swift`, `TVSportsHubView.swift`,
  `TVSportsEventViews.swift`, `TVPlayerFeedBrowsers.swift`): 50+ canonical sports networks, all 8
  active `ESPNMapping` endpoints + verified tvOS Sports Hub shelf for NCAAB, UFC, F1, and NASCAR Cup
  (Boxing probed HTTP 400/404, not claimed live-supported), doubleheader Game 1/2 guards +
  corroborated rain-delay/reschedule (> `±15 min` up to 4h), 30+ localized international soccer
  aliases, freshness/completeness-checked cross-slate broadcaster exclusivity + evidenced-only feed
  tags, in-player instant alternate/ranked feed switcher backed by `proactiveAssociationCache`
  (`0.0015 ms` hit), length-bucketed 40k fuzzy index (`4.18/6.76 ms` warm p50/p95), integrated
  on-device `TVSportsLocalTrigramRanker`, salted reversible `TVProviderPatternStore`, and local
  sanitized clearable `TVSanitizedMissTelemetryStore`. See [docs/tvos-sports-intelligence-v2.md](docs/tvos-sports-intelligence-v2.md).
  Verified via host checks (frozen 71/71 precision, 71/109 recall, 0/74 false autoplay; 64-event
  held-out `48/48` coverage, `48/48` Top-1, `0/16` false autoplay; Batch 6 all 6 pillars passed;
  439/439 radio/social) AND compile-only generic tvOS Release build (`** BUILD SUCCEEDED **`, exit 0).
- **Physical acceptance:** Build 16 still needs the
  [catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending) and
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending) checks on Apple TV.
  No device or simulator was used for this batch.
- **Next:** complete Build 16 Apple TV acceptance, fold any device findings into the next
  consolidated release, and evaluate doubles pair parsing before broadening autoplay.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
