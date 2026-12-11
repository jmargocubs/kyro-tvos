# Kyro X — tvOS Status

Last reconciled: 2026-12-11.

- **Published release (immutable):** Build 16 (`1.0.0/16`, source `770966cb87c6515ae861ea33ac203d8541dd04bf`),
  verified unsigned arm64, minimum tvOS 26.0. Both live Nullsign catalogs and the direct
  download are verified; Builds 15, 14 and 13 remain listed. See [RELEASES.md](RELEASES.md).
- **Local development batch (unpushed, no packaging/publishing):** Sports Intelligence Engine 2.0
  (`TVSportsIntelligenceEngine.swift`, `TVSportsExtendedSchedule.swift`, `KyroSportsChannelIndex.swift`,
  `LiveTVService.swift`, `TVSportsEventViews.swift`): 50+ canonical sports networks, all 8 active
  `ESPNMapping` endpoints + verified tvOS-only extended schedule client/mapper for NCAAB, UFC, F1,
  and NASCAR Cup (HTTP 200 confirmed), length-bucketed 40k fuzzy index (`3.91/4.36 ms` warm p50/p95,
  30× speedup), proactive vs. on-demand bounded cache (`0.0018 ms` proactive hit), multi-evidence
  corroboration (Paths A/B/C/D + `±15 min` zoned kickoff tolerance + curated international soccer
  aliases + cross-slate broadcaster exclusivity), integrated on-device `TVSportsLocalTrigramRanker`,
  4-way availability states distinguishing missing provider streams from matching misses, and salted
  reversible `TVProviderPatternStore`. See [docs/tvos-sports-intelligence-v2.md](docs/tvos-sports-intelligence-v2.md).
  Verified via host checks (frozen 71/71 precision, 71/109 recall, 0/74 false autoplay; 64-event
  held-out `48/48` coverage, `48/48` Top-1, `0/16` false autoplay; Path C `6/6` auto, `0/12` false;
  Path D `1/1` auto, `0/5` false; extended schedule E2E `4/4` verified, `4/4` adversarial rejected;
  439/439 radio/social) AND compile-only generic tvOS Release build (`** BUILD SUCCEEDED **`, exit 0).
- **Physical acceptance:** Build 16 still needs the
  [catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending) and
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending) checks on Apple TV.
  No device or simulator was used for this batch.
- **Next:** complete Build 16 Apple TV acceptance, fold any device findings into the next
  consolidated release, and evaluate doubles pair parsing before broadening autoplay.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
