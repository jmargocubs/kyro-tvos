# Build 9: Meilisearch server-order trust (Kyro tvOS)

## Client change

When a catalog search page reports `search_diagnostics.provider == meilisearch` with an empty `fallback_reason`, tvOS keeps Silo’s item order and reported total. Postgres and Meili-fallback pages use Build 8 `KyroSearchMatch` local ranking (`usesTitleRelevance=true`), matching iOS provider-aware behavior.

- `CatalogSearchOrderPolicy` lives next to catalog diagnostics in `APIv2CatalogModels.swift`.
- `CatalogListPage` carries `searchDiagnostics` into `SearchViewModel`.
- Local ranking metadata includes genres, studios, networks, series title, overview and year.
- Estimated Meili totals (`total_exact=false`) render with a `+` suffix; See All trusts `hasMore` over an inexact total.
- Pagination still dedupes by `contentId`; search generations still drop stale responses.
- Search UI, TV catalog grid focus, and remote navigation stay as they were.

Kyro does not talk to Meilisearch directly. No separate Meili container.

## Validation

- Host: `bash scripts/run-search-order-host-checks.sh`
- XCTest: `CatalogV2Tests` Meili policy, diagnostics plumbing, year/studio metadata
- Compared against production Silo Meili API (`provider=meilisearch`, empty `fallback_reason`, windowed `total_exact=false` at limit 60)
- No simulator, physical device, IPA, or publication in this step

## Related

- iOS notes live in the `kyro-ios` worktree at `docs/kyro-development/BUILD9-MEILISEARCH-ORDER.md`.
