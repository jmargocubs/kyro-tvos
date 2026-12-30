import Foundation

/// Small facade so high-traffic UI can depend on Kyro domain types without
/// importing Silo adapter details at every call site.
@MainActor
enum MediaServerGate {
    static var client: any MediaServerClient { MediaServerSession.client }

    static func currentAuthSession() async throws -> KyroAuthSession {
        try await client.currentAuthSession()
    }

    static func homeRows() async throws -> [KyroHomeRow] {
        try await client.homeRows()
    }

    static func libraries() async throws -> [KyroLibrary] {
        try await client.libraries()
    }

    static func item(id: String) async throws -> KyroMediaItem {
        try await client.item(id: KyroItemID(rawValue: id))
    }

    static func search(query: String) async throws -> [KyroMediaItem] {
        try await client.search(query: query)
    }

    /// Sync the session adapter with the registry's active entry.
    static func syncFromRegistry() {
        let kind = ServerRegistry.shared.activeServer?.serverKind ?? .silo
        MediaServerSession.activate(kind: kind)
    }
}
