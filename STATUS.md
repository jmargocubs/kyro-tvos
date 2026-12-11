# Kyro X — tvOS Status

Last reconciled: 2026-12-11.

- **Published release (immutable):** Build 16 (`1.0.0/16`, source `770966cb87c6515ae861ea33ac203d8541dd04bf`),
  verified unsigned arm64, minimum tvOS 26.0. Both live Nullsign catalogs and the direct
  download are verified; Builds 15, 14 and 13 remain listed. See [RELEASES.md](RELEASES.md).
- **Local development batch (unpushed, no packaging/publishing):** Sports Intelligence Engine 2.0
  (`TVSportsIntelligenceEngine.swift`, `LiveTVService.swift`, `TVSportsEventViews.swift`):
  50+ canonical sports networks, all 8 existing schedule endpoints connected end-to-end (NCAAB,
  Combat, Motorsports adapters fixture-verified only; no schedule endpoints yet), proactive vs.
  on-demand bounded association cache (`0.0013 ms` proactive hit, `0.0019 ms` invalidation),
  multi-evidence corroboration (summary+broadcaster, tennis both-initials+broadcaster, Path C
  undated broadcaster-corroborated team slots with `classic`/`replay`/conflict vetoes), integrated
  on-device `TVSportsLocalTrigramRanker` for manual candidates alongside verified feeds, 4-way
  availability states, and salted reversible `TVProviderPatternStore`. See
  [docs/tvos-sports-intelligence-v2.md](docs/tvos-sports-intelligence-v2.md).
  Verified via host checks (frozen 71/71 precision, 71/109 recall, 0/74 false autoplay; 64-event
  held-out v1 `16/48 -> v2 24/48` auto, `0/16` false autoplay, `48/48` coverage, integrated Top-1
  `48/48`; separate 24-case Path C `6/6` corroborated auto, `0/12` false autoplay; length-bucketed
  40,002-ch stress `3.98/4.37 ms` warm p50/p95, `+27.1 MiB`; 439/439 radio/social). Compile-only
  generic tvOS Release build passed on `a5ecc25d`; re-run after the length-bucket optimization was
  deferred due to a competing `InfraForge` `xcodebuild` (PID 35636).
- **Physical acceptance:** Build 16 still needs the
  [catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending) and
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending) checks on Apple TV.
  No device or simulator was used for this batch.
- **Next:** complete Build 16 Apple TV acceptance, fold any device findings into the next
  consolidated release, and evaluate doubles pair parsing before broadening autoplay.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
