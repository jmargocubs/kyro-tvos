# Kyro X — tvOS Status

Last reconciled: 2026-12-11.

- **Development source:** Build 16, `770966cb87c6515ae861ea33ac203d8541dd04bf`
  in the canonical `kyro-tvos` checkout on `main`. Keeps Build 14 performance
  work, Build 15 catch-up fixes, and the dedicated tennis singles identity fix.
  The private branch was not pushed as part of this assignment.
- **Packaged and published:** Build 16 (1.0.0/16), verified unsigned arm64,
  minimum tvOS 26.0. Both live Nullsign catalogs and the direct download were
  verified. Builds 15, 14 and 13 remain listed. See [RELEASES.md](RELEASES.md).
- **Physical acceptance:** unknown for the current identity. Build 14 failed
  the owner's catch-up and tennis checks; speed improvement is unconfirmed.
  Build 16 needs the [catch-up](docs/tvos-build15.md#apple-tv-acceptance--pending)
  and [Sports](docs/tvos-tennis-identity.md#apple-tv-acceptance--pending)
  checks. No device or simulator was used for this assignment.
- **Next:** run the Apple TV checks before broadening automatic sports identity.
  Local match confirmation and a larger accuracy corpus are separate follow-ups.
- The original shared repository and worktrees remain recovery-only.
  Existing local artifacts and bridge data were preserved.
