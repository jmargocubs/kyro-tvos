# Kyro X — tvOS Status

Last reconciled: 2026-12-12.

- **Latest published release:** Build 17 (`1.0.0/17`, source `4711e920902184f70c1df414b9c32893c26e3e69`,
  Corresponding Source export `17ee9d368a3b88aae8e013e490ab9989bff18749`), verified unsigned arm64,
  minimum tvOS 26.0, SHA-256 `030d410102b63ab543df512193167c5155f5e81bd0020070afa8d33ada54b2df`.
  T3 attachment delivered; both live Nullsign catalogs (`source.json`, `tvos-source.json`) head
  Build 17 and retain Builds 16, 15, 14, and 13 for rollback. Live IPA download SHA-256, catalog
  validation, Pages deployment, Corresponding Source archive, and public source snapshot (`719ff610`)
  are all verified. See [RELEASES.md](RELEASES.md) and [docs/tvos-sports-intelligence-v2.md](docs/tvos-sports-intelligence-v2.md).
- **Latest local tvOS work (unreleased on `main`):** Playback startup instrumentation and
  channel-switching optimization pass (proactive Sports cache reuse on tap, zero-network engine
  and loopback relay prewarming, immediate outgoing upstream socket cancellation on channel switch,
  and monotonic generation-guarded startup telemetry separating decoded video frame from motion
  proxy). Verified via host checks/benchmarks and generic tvOS Release compile (`SiloTV`,
  compile-only); not packaged or published. See [docs/tvos-playback-startup.md](docs/tvos-playback-startup.md).
- **Physical acceptance:** Build 17 owner spot-check reported `3/3` live sports events
  automatically selected the correct stream and displayed live video (estimated `<=5s`, not timed).
  Timed startup stage verification and the remaining Build 15/16/17 Apple TV checklists
  ([catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending),
  [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending), Confirm Match / Remove
  Confirmation, in-player alternate/ranked feed switcher, More Sports shelf) remain pending.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
