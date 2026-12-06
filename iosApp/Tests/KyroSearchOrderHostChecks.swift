#if KYRO_SEARCH_ORDER_HOST_TESTS
import Foundation

/// Host checks for Meilisearch provider-aware search ranking on tvOS.
/// Compiles without a simulator.
@main
enum KyroSearchOrderHostChecks {
    private static var count = 0

    private static func check(_ valid: Bool, _ message: String) {
        precondition(valid, message)
        count += 1
    }

    static func main() {
        check(CatalogSearchOrderPolicy.prefersServerOrder(provider: "meilisearch", fallbackReason: nil),
              "meilisearch without fallback keeps server order")
        check(CatalogSearchOrderPolicy.prefersServerOrder(provider: "meilisearch", fallbackReason: ""),
              "empty fallback reason still trusts meilisearch")
        check(!CatalogSearchOrderPolicy.prefersServerOrder(provider: "meilisearch", fallbackReason: "search index rebuild required"),
              "meilisearch fallback uses local ranking")
        check(!CatalogSearchOrderPolicy.prefersServerOrder(provider: "postgres", fallbackReason: nil),
              "postgres keeps Build 8 native ranking")
        check(!CatalogSearchOrderPolicy.prefersServerOrder(provider: nil, fallbackReason: nil),
              "missing provider keeps local ranking")

        check(KyroSearchMatch("Forrest Gump", "forrest gump") == .exact, "exact title")
        check(KyroSearchMatch.relevance(title: "Cast Away", metadata: ["Tom Hanks"], normalized: "tom hanks") == .metadata,
              "cast metadata survives local ranking")
        check(KyroSearchMatch.relevance(title: "Dune", metadata: ["2021"], normalized: "2021") == .metadata,
              "year metadata survives local ranking")
        check(KyroSearchMatch.relevance(title: "Dune", metadata: ["Legendary"], normalized: "legendary") == .metadata,
              "studio metadata survives local ranking")
        check(KyroSearchMatch.relevance(title: "Cast Away", metadata: ["Tom Hanks"], normalized: "han") == .none,
              "partial actor names do not create false hits")

        let ranked = ["Take Two", "Pardon My Take", "My Take"].rankedByMatch("pardon my take") { $0 }
        check(ranked == ["Pardon My Take"], "unrelated titles do not pad local ranking")

        print("Search order: \(count) checks passed.")
    }
}
#endif
