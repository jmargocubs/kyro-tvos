import Foundation

// Silo Adapter — ORIGIN: wraps SiloAPI / APIv2Client (Silo Apple–derived).
// LICENSE: AGPL-3.0-or-later (see repository LICENSE + APPSTORE-EXCEPTION.md).
// This actor is the production MediaServerClient for Silo Server. It is not
// Kyro product identity. Prefer MediaServerSession / MediaServerClient at
// app call sites; keep Silo wire details inside this adapter.

/// Production ``MediaServerClient`` for Silo Server.
///
/// Translates Silo `/api/v2` responses into Kyro domain models. Call sites that
/// still need Silo-specific surfaces (Live TV, Watch Party, AI, …) may use
/// ``MediaServerGate/silo`` while those capabilities remain Silo-only.
actor SiloMediaServerAdapter: MediaServerClient {
    static let shared = SiloMediaServerAdapter()

    let serverKind: MediaServerKind = .silo
    let capabilities: MediaServerCapabilities = .silo

    /// Underlying Silo facade (still widely referenced during migration).
    nonisolated var siloAPI: SiloAPI { .shared }

    func currentServerURL() async -> String {
        await siloAPI.currentServerUrl()
    }

    func currentAccessToken() async -> String? {
        await siloAPI.currentAccessToken()
    }

    func currentProfileID() async -> String? {
        await siloAPI.currentProfileId()
    }

    func currentAuthSession() async throws -> KyroAuthSession {
        let user = try await siloAPI.currentUser()
        let url = await siloAPI.currentServerUrl()
        let profile = await siloAPI.currentProfileId()
        let token = await siloAPI.currentAccessToken()
        return SiloDomainMapping.authSession(
            user: user,
            serverURL: url,
            profileID: profile,
            accessTokenPresent: token != nil
        )
    }

    func homeRows() async throws -> [KyroHomeRow] {
        let read = try await siloAPI.homeSections()
        return read.sections.map(SiloDomainMapping.homeRow(from:))
    }

    func libraries() async throws -> [KyroLibrary] {
        let response = try await siloAPI.libraries()
        return response.libraries.map(SiloDomainMapping.library(from:))
    }

    func item(id: KyroItemID) async throws -> KyroMediaItem {
        let detail = try await siloAPI.itemDetail(contentId: id.rawValue)
        return SiloDomainMapping.item(from: detail)
    }

    func search(query: String, limit: Int) async throws -> [KyroMediaItem] {
        let page = try await siloAPI.catalogPage(.search(query, type: nil, limit: limit))
        return page.response.items.map(SiloDomainMapping.item(from:))
    }

    func similarItems(id: KyroItemID, limit: Int) async throws -> [KyroMediaItem] {
        let items = try await siloAPI.recommendationsSimilar(contentId: id.rawValue, limit: limit)
        return items.map(SiloDomainMapping.item(from:))
    }

    func favoriteItems() async throws -> [KyroMediaItem] {
        let response = try await siloAPI.favorites()
        return response.items.map(SiloDomainMapping.item(from:))
    }

    func watchlistItems() async throws -> [KyroMediaItem] {
        let response = try await siloAPI.watchlist()
        return response.items.map(SiloDomainMapping.item(from:))
    }

    func seasons(seriesID: KyroItemID) async throws -> [KyroSeasonSummary] {
        let response = try await siloAPI.seasons(seriesId: seriesID.rawValue)
        return response.seasons.map { SiloDomainMapping.season(from: $0, seriesID: seriesID) }
    }

    func episodes(seriesID: KyroItemID, seasonNumber: Int) async throws -> [KyroEpisode] {
        let response = try await siloAPI.episodes(seriesId: seriesID.rawValue, seasonNumber: seasonNumber)
        return response.episodes.map { SiloDomainMapping.episode(from: $0, seriesID: seriesID) }
    }

    func preparePlayback(_ request: KyroPlaybackRequest) async throws -> KyroPlaybackSession {
        let detail = try await siloAPI.watchDetail(contentId: request.itemID.rawValue)
        let mapped = SiloDomainMapping.watchDetail(from: detail)
        return KyroPlaybackSession(
            itemID: request.itemID,
            playURL: mapped.streamURL,
            accessToken: await currentAccessToken(),
            startPositionSeconds: request.startPositionSeconds ?? mapped.startPositionSeconds,
            transcoding: false,
            backendSessionID: mapped.mediaSourceID
        )
    }

    func watchDetail(id: KyroItemID) async throws -> KyroWatchDetail {
        let detail = try await siloAPI.watchDetail(contentId: id.rawValue)
        return SiloDomainMapping.watchDetail(from: detail)
    }

    func dismissContinueWatching(itemID: KyroItemID, progressUpdatedAt: String) async throws {
        try await siloAPI.dismissContinueWatchingItem(
            contentId: itemID.rawValue,
            progressUpdatedAt: progressUpdatedAt
        )
    }

    func dismissNextUp(itemID: KyroItemID, seriesID: KyroItemID) async throws {
        try await siloAPI.dismissNextUpItem(
            contentId: itemID.rawValue,
            seriesId: seriesID.rawValue
        )
    }
}
