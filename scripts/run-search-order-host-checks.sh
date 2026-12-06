#!/bin/bash
# Meilisearch / Build 8 search-order host checks for tvOS. Runs on the Mac without a simulator.
set -euo pipefail
cd "$(dirname "$0")/.."
OUTPUT="$(mktemp -d /private/tmp/kyro-search-order-checks.XXXXXX)"
# Minimal policy stub so the host binary does not pull the full APIv2 catalog models.
cat > "$OUTPUT/CatalogSearchOrderPolicy.swift" <<'EOF'
enum CatalogSearchOrderPolicy {
    static func prefersServerOrder(provider: String?, fallbackReason: String?) -> Bool {
        provider == "meilisearch" && (fallbackReason ?? "").isEmpty
    }
}
EOF
xcrun swiftc -D KYRO_SEARCH_ORDER_HOST_TESTS -parse-as-library -o "$OUTPUT/search-order" \
  iosApp/Tests/KyroSearchOrderHostChecks.swift \
  iosApp/iosApp/Screens/Search/KyroSearchRelevance.swift \
  "$OUTPUT/CatalogSearchOrderPolicy.swift"
"$OUTPUT/search-order"
