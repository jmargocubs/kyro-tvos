# Kyro X tvOS Repository Status

Last verified: 2026-12-08. See `RELEASES.md` for the verified release ledger and
`docs/tvos-build12.md` for the development/build evidence.

## Canonical development environment

- T3 project: `Kyro X — tvOS` (`mcp:19a3bc3c-d990-41a5-abc1-2f0bfeef4775`)
- Permanent checkout: `~/.t3/projects/kyro-tvos`
- Private repository: `https://github.com/jmargocubs/kyro-tvos`
- Canonical branch: `main`
- Migrated source checkpoint: Build 12, commit
  `d5247de41862c5c029361ac2b2dc6a833fb3e642`.
- Permanent idle T3 conversation: [Kyro X tvOS — Development](t3-thread://v2/6e4d805b-e1f7-4973-807d-c600bdfb8c2b/mcp:launch:445b51c7b35925b6bd869359615df34e9112acb5c90c9b3765b068968d48f785)
  (thread `mcp:launch:445b51c7b35925b6bd869359615df34e9112acb5c90c9b3765b068968d48f785`).
- T3 default: Local mode; GPT-6.2 Sol, medium reasoning, default service tier.
- Development Bridge route: `kyro-tvos`; route remains suspended. No queued task
  was dispatched by this migration.

## Current release state

The authoritative, separated state for the Build 12 checkpoint and later
packaging is in the repository-root `RELEASES.md`. At migration time Build 12
was source-only; the original Build 11 prerelease was the latest verified
package. Do not infer physical acceptance from compilation or packaging.

## Repository and automation

The canonical Git remote `origin` is `jmargocubs/kyro-tvos`. A read-only,
fetch-only `silo-upstream` remote preserves the upstream relationship to
`Silo-Server/silo-apple`; it is not the primary repository identity and its push
URL is disabled. The historical shared repository `jmargocubs/Kyro`, its
branches, tags, worktrees, and recovery material were retained separately and
were not modified by this documentation record. The new repository is private;
GitHub Actions are disabled and no workflow was dispatched for this migration.
The permanent conversation is idle and has not been assigned development work.
