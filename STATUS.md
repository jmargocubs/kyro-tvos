# Kyro X — tvOS Status

Last reconciled: 2026-12-16.

- **Latest published release:** Build 18 (`1.0.0/18`, source `6d2316cab6e15f2be712cdc8e7004ef02c980b9e`),
  verified unsigned arm64, minimum tvOS 26.0, SHA-256
  `e8be04129debd31563e390af4c98bdea98052b3f7b2660ba777c95ebd008ffe5`. T3 attachment delivered
  (`mcp:ad9be25a-63e1-4a0d-8046-edcce04c8e33`); both live Nullsign catalogs (`source.json`,
  `tvos-source.json`, catalog commit `9d2b86b8`) head Build 18 and retain Builds 17, 16, 15, 14,
  and 13 for rollback. Live IPA download SHA-256, catalog validation (`49036664767`), Pages
  deployment (`49036665021`), Corresponding Source archive (`b9820e6f`), and public source
  snapshot (`40a5deb7`) are all verified. See [RELEASES.md](RELEASES.md) and
  [docs/tvos-playback-startup.md](docs/tvos-playback-startup.md).
- **Physical acceptance:** pending for Build 18 (no simulator or device was used). Build 17 owner
  spot-check reported `3/3` live sports events automatically selected the correct stream and
  displayed live video (estimated `<=5s`, not timed). Timed startup stage verification and the
  remaining Build 15–18 Apple TV checklists
  ([catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending),
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending),
  [playback startup plan](docs/tvos-playback-startup.md#recommended-timed-apple-tv-acceptance-plan))
  remain pending.
- **Home artwork development:** tvOS-only cards and focus backdrops now combine current guide/track
  text and station/channel identity with locally drawn category-level scenes. Reused provider-level
  Radio marks are suppressed within Home; unique source-provided logos still use the shared image
  pipeline. Audit found no EPG artwork/ID contract or verified Home channel↔sports event mapping;
  TMDB APIs cover identified movie/series results only, and Radio track-art rights remain disabled.
  Host resolution bench (14 stations, n=31) improved repeated p50/p95 `0.388/0.438 ms` to batched
  `0.027/0.027 ms`; this excludes image decode/cache/compositor/device time. Radio/social host checks
  passed (`443/443`) and generic tvOS Release compile passed. XCTest target still has existing missing
  `KyroXMPlaylist` / `TVLivePreviousChannelMemo` symbols; equivalent policy checks run in the host
  harness. No package/publication; visual Apple TV acceptance remains required.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
