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
- **Latest published release:** Build 19 (`1.0.0/19`, source `11fe8585`, Corresponding Source export
  `a62c5a13`), unsigned arm64, tvOS 26.0, SHA-256
  `6ff14ef5538cf62205bd2625b0d41015f0600387af21a17935ce3ae31abc43de`. Both live Nullsign catalogs
  (commit `40295f29`) head Build 19 and retain Build 18 and earlier for rollback; live download
  hash, Validate, Pages, source archive and public snapshot (`87feb83a`) verified. Adds Home Live
  Now matchup logos and library/TMDB programme stills; Radio imagery unchanged. See
  [RELEASES.md](RELEASES.md) and [docs/tvos-home-dynamic-artwork.md](docs/tvos-home-dynamic-artwork.md).
- **Open:** artwork hit rate and appearance need the owner's Apple TV. `SiloTVTests` compiles but
  has not been executed. The iOS scheme in this repo does not compile (pre-existing
  `TVLibraryTabType` error in `TVLibraryPillRow.swift`, unchanged since Build 18).
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
