# Kyro X — tvOS Status

Last reconciled: 2026-12-10.

## Development

- Canonical checkout: `~/.t3/projects/kyro-tvos`, branch `main`.
- Migrated repository HEAD: `af07a38ad8943533761d0585b5c6dcb442dcbf26`.
- Current product development checkpoint: Build 14 (performance only), from
  local source changes on top of the migrated HEAD above. The Build 13 and 14
  changes were not committed or pushed. Build 12's approved source was `d5247de41862c5c029361ac2b2dc6a833fb3e642`.

## Release state

Build 14 is packaged and published to Nullsign; Build 13 remains the rollback.
See [`RELEASES.md`](RELEASES.md) for evidence and the separate acceptance state.
Physical acceptance of Builds 13 and 14 is pending; use the
[`Build 13 Apple TV checklist`](docs/tvos-build13.md#owner-acceptance--pending)
and the [`Build 14 checklist`](docs/tvos-build14-performance.md#apple-tv-checklist).

## Current technical status

- Build 12 host regressions and fresh unsigned arm64 Release archive/IPA
  validation are documented in [`docs/tvos-build12.md`](docs/tvos-build12.md)
  and [`RELEASES.md`](RELEASES.md).
- Build 13 passed 448 host checks and generic tvOS Release compilation.
  GitHub Pages deployed the catalog; the separate catalog Validate job failed
  on an iOS Rooms filename expectation. No iOS changes were made.
- Known limitations and operational caveats are in
  [`KNOWN-ISSUES.md`](KNOWN-ISSUES.md).
- The old shared repository and worktree remain recovery-only. Routine work
  belongs in the canonical repository above.

## Snapshot refresh 2026-12-11

- Verified 2026-12-11 via git: branch `main`, HEAD `af07a38a 2026-12-08 docs: record independent tvOS repository baseline`.
- Working tree: 35 dirty path(s) (25 tracked modified, 10 untracked) at snapshot time. Dirty work is preserved as-is; this snapshot changed no source files and committed nothing.

## Blockers / next (re-verified 2026-12-11)

- Physical acceptance of Builds 13 and 14 pending (owner checklists in `docs/tvos-build13.md`, `docs/tvos-build14-performance.md`).
- Catalog Validate job failed on an iOS Rooms filename expectation; no iOS changes were made from here.
- Owner runs the Build 13/14 Apple TV checklists; record results before advancing acceptance state.
