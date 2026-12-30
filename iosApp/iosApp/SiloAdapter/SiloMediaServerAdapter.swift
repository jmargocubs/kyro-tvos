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
/// ``siloAPI`` directly while those capabilities remain Silo-only.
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

    func search(query: String) async throws -> [KyroMediaItem] {
        let page = try await siloAPI.catalogPage(.search(query, type: nil, limit: 40))
        return page.response.items.map(SiloDomainMapping.item(from:))
    }

    func preparePlayback(_ request: KyroPlaybackRequest) async throws -> KyroPlaybackSession {
        // Playback URL assembly remains on the Silo-specific player path for
        // now; this returns a session shell so UI can depend on the protocol.
        // Full clean-room playback orchestration is a later rewrite slice.
        KyroPlaybackSession(
            itemID: request.itemID,
            playURL: nil,
            accessToken: await currentAccessToken(),
            startPositionSeconds: request.startPositionSeconds ?? 0,
            transcoding: false,
            backendSessionID: nil
        )
    }
}
