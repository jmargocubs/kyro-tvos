# Kyro X — tvOS Status

Last reconciled: 2026-12-11.

- **Published release (immutable):** Build 16 (`1.0.0/16`, source `770966cb87c6515ae861ea33ac203d8541dd04bf`),
  verified unsigned arm64, minimum tvOS 26.0. Both live Nullsign catalogs and the direct
  download are verified; Builds 15, 14 and 13 remain listed. See [RELEASES.md](RELEASES.md).
- **Local development batch (unpushed, no intermediate IPA):** Sports Intelligence Engine 2.0
  Batches 1–3 (`TVSportsIntelligenceEngine.swift`, `LiveTVService.swift`, `TVSportsEventViews.swift`):
  50+ canonical sports networks, sport adapters (all 8 active leagues + NCAAB, Combat, Motorsports),
  proactive bounded event-channel association cache (`TVSportsProactiveAssociationCache`, 48-cap,
  5-min TTL, revision/confirmation invalidation), multi-evidence corroboration, unified ranked manual
  candidates alongside verified feeds, 4-way availability states, salted reversible
  `TVProviderPatternStore`, and on-device `TVSportsLocalTrigramRanker` A/B evaluation. See
  [docs/tvos-sports-intelligence-v2.md](docs/tvos-sports-intelligence-v2.md).
  Verified via host checks: frozen corpus 71/71 precision, 71/109 recall, 0/74 false autoplay;
  extended adapters (18 cases) 7/7 verified, 3/3 uncertain, 8/8 rejected, 0/8 false autoplay;
  64-event held-out suite (48 live + 16 adv in 10,002-ch catalog) v1 `16/48 -> v2 24/48` auto,
  `0/16` false autoplay, `48/48` coverage, Top-1 `46/48` det vs `47/48` trigram+linear, `+8.1 MiB`
  resident delta; 439/439 radio/social. Full generic-tvOS `xcodebuild` deferred because a competing
  iOS Build 24 `xcodebuild` (PID 16997) was actively running on this 8 GB Mac.
- **Physical acceptance:** Build 16 still needs the
  [catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending) and
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending) checks on Apple TV.
  No device or simulator was used for this batch.
- **Next:** complete Build 16 Apple TV acceptance, fold any device findings into the next
  consolidated release, and evaluate doubles pair parsing before broadening autoplay.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
