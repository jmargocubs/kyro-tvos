import Foundation

/// Small facade so high-traffic UI can depend on Kyro domain types without
/// importing Silo adapter details at every call site.
enum MediaServerGate {
    /// Transitional Silo wire facade for screens that still need APIv2 DTOs,
    /// Live TV, downloads, requests, or peer-control. Prefer typed methods
    /// below when a Kyro domain shape exists.
    ///
    /// Nonisolated so background actors can reach it the same way they
    /// previously reached ``SiloAPI/shared``.
    nonisolated static var silo: SiloAPI { .shared }

    @MainActor
    static var client: any MediaServerClient { MediaServerSession.client }

    @MainActor
    static var capabilities: MediaServerCapabilities {
        get async { await MediaServerSession.capabilities }
    }

    @MainActor
    static var serverKind: MediaServerKind {
        get async { await MediaServerSession.kind }
    }

    // MARK: Session / auth

    @MainActor
    static func currentServerURL() async -> String {
        await client.currentServerURL()
    }

    @MainActor
    static func currentAccessToken() async -> String? {
        await client.currentAccessToken()
    }

    @MainActor
    static func currentProfileID() async -> String? {
        await client.currentProfileID()
    }

    @MainActor
    static func currentAuthSession() async throws -> KyroAuthSession {
        try await client.currentAuthSession()
    }

    // MARK: Library / browse / search

    @MainActor
    static func homeRows() async throws -> [KyroHomeRow] {
        try await client.homeRows()
    }

    /// Transitional Home document (`SectionsResponse`) via clean-room transport.
    @MainActor
    static func homeSections() async throws -> SectionsResponse {
        try await client.homeSectionsDocument()
    }

    @MainActor
    static func libraries() async throws -> [KyroLibrary] {
        try await client.libraries()
    }

    /// Transitional library list (`LibrariesResponse`) via clean-room transport.
    @MainActor
    static func librariesList() async throws -> LibrariesResponse {
        try await client.librariesDocument()
    }

    @MainActor
    static func item(id: String) async throws -> KyroMediaItem {
        try await client.item(id: KyroItemID(rawValue: id))
    }

    @MainActor
    static func item(id: KyroItemID) async throws -> KyroMediaItem {
        try await client.item(id: id)
    }

    @MainActor
    static func search(query: String, limit: Int = 40) async throws -> [KyroMediaItem] {
        try await client.search(query: query, limit: limit)
    }

    @MainActor
    static func searchPage(
        query: String,
        type: String? = nil,
        limit: Int = 40,
        cursor: String? = nil
    ) async throws -> KyroCatalogPage {
        try await client.searchPage(query: query, type: type, limit: limit, cursor: cursor)
    }

    @MainActor
    static func similarItems(id: String, limit: Int = 12) async throws -> [KyroMediaItem] {
        try await client.similarItems(id: KyroItemID(rawValue: id), limit: limit)
    }

    @MainActor
    static func favoriteItems() async throws -> [KyroMediaItem] {
        try await client.favoriteItems()
    }

    @MainActor
    static func watchlistItems() async throws -> [KyroMediaItem] {
        try await client.watchlistItems()
    }

    @MainActor
    static func seasons(seriesID: String) async throws -> [KyroSeasonSummary] {
        try await client.seasons(seriesID: KyroItemID(rawValue: seriesID))
    }

    @MainActor
    static func episodes(seriesID: String, seasonNumber: Int) async throws -> [KyroEpisode] {
        try await client.episodes(
            seriesID: KyroItemID(rawValue: seriesID),
            seasonNumber: seasonNumber
        )
    }

    // MARK: Playback

    @MainActor
    static func preparePlayback(_ request: KyroPlaybackRequest) async throws -> KyroPlaybackSession {
        try await client.preparePlayback(request)
    }

    @MainActor
    static func watchDetail(id: String) async throws -> KyroWatchDetail {
        try await client.watchDetail(id: KyroItemID(rawValue: id))
    }

    // MARK: Progress / personal

    @MainActor
    static func dismissContinueWatching(contentId: String, progressUpdatedAt: String) async throws {
        try await client.dismissContinueWatching(
            itemID: KyroItemID(rawValue: contentId),
            progressUpdatedAt: progressUpdatedAt
        )
    }

    @MainActor
    static func dismissNextUp(contentId: String, seriesId: String) async throws {
        try await client.dismissNextUp(
            itemID: KyroItemID(rawValue: contentId),
            seriesID: KyroItemID(rawValue: seriesId)
        )
    }

    /// Sync the session adapter with the registry's active entry.
    @MainActor
    static func syncFromRegistry() {
        let kind = ServerRegistry.shared.activeServer?.serverKind ?? .silo
        MediaServerSession.activate(kind: kind)
    }
}
