import Foundation

/// Clean-room Silo Server catalog client used by ``SiloMediaServerAdapter``.
///
/// Speaks published `/api/v2` routes from Silo's OpenAPI contract. Session
/// credentials come from ``TokenStore`` (shared persistence). This type does
/// not call ``SiloAPI`` or ``APIv2Client``.
actor SiloCatalogTransport {
    static let shared = SiloCatalogTransport()

    private let tokens: TokenStore

    init(tokens: TokenStore = .shared) {
        self.tokens = tokens
    }

    // MARK: Session mirrors (for MediaServerClient)

    func currentServerURL() async -> String {
        await tokens.getServerUrl()
    }

    func currentAccessToken() async -> String? {
        await tokens.getAccessToken()
    }

    func currentProfileID() async -> String? {
        await tokens.getProfileId()
    }

    // MARK: Reads

    func accountMe() async throws -> SiloWireAccount {
        try await SiloWireHTTP.get("/api/v2/account/me", session: try await session(requiresProfile: false))
    }

    func userLibraries() async throws -> [SiloWireUserLibrary] {
        try await collectPages { cursor in
            var query: [String: String] = [:]
            if let cursor { query["cursor"] = cursor }
            let page: SiloWireUserLibraryPage = try await SiloWireHTTP.get(
                "/api/v2/user/libraries",
                query: query,
                session: try await session(requiresProfile: false)
            )
            return (page.items, page.page)
        }
    }

    func homeSections(itemLimit: Int? = 24) async throws -> [SiloWireHomeSection] {
        var query: [String: String] = [:]
        if let itemLimit {
            query["item_limit"] = String(itemLimit)
        }
        let response: SiloWireHomeSectionsResponse = try await SiloWireHTTP.get(
            "/api/v2/home/sections",
            query: query,
            session: try await session(requiresProfile: true)
        )
        return response.sections
    }

    /// Full Home document (OpenAPI `/api/v2/home/sections`) with artwork
    /// sizing. Used by Home UI until rows are `KyroHomeRow`-native.
    func homeSectionsDocument() async throws -> SectionsResponse {
        let wireSession = try await session(requiresProfile: true)
        let query = await ImageSizeCapability.shared.requestQueryForImageRequest(.home)
        return try await SiloWireHTTP.getSectionsResponse(
            "/api/v2/home/sections",
            query: query,
            session: wireSession
        )
    }

    func catalogItem(id: String) async throws -> SiloWireCatalogItemDetail {
        let escaped = pathSegment(id)
        return try await SiloWireHTTP.get(
            "/api/v2/catalog/items/\(escaped)",
            session: try await session(requiresProfile: true)
        )
    }

    func search(query: String, limit: Int) async throws -> [SiloWireCatalogItem] {
        try await searchPage(query: query, type: nil, limit: limit, cursor: nil).items
    }

    func searchPage(
        query: String,
        type: String?,
        limit: Int,
        cursor: String?
    ) async throws -> SiloWireCatalogSearchPage {
        let body = SiloWireCatalogQueryBody(q: query, limit: limit, type: type, cursor: cursor)
        return try await SiloWireHTTP.postJSON(
            "/api/v2/catalog/query",
            body: body,
            session: try await session(requiresProfile: true)
        )
    }

    func similarItems(id: String, limit: Int) async throws -> [SiloWireCatalogItem] {
        let escaped = pathSegment(id)
        let page: SiloWireCatalogItemPage = try await SiloWireHTTP.get(
            "/api/v2/recommendations/similar/\(escaped)",
            query: ["limit": String(limit)],
            session: try await session(requiresProfile: true)
        )
        return page.items
    }

    func favorites() async throws -> [SiloWireCatalogItem] {
        try await collectPages { cursor in
            var query: [String: String] = ["limit": "100"]
            if let cursor { query["cursor"] = cursor }
            let page: SiloWireCatalogItemPage = try await SiloWireHTTP.get(
                "/api/v2/favorites",
                query: query,
                session: try await session(requiresProfile: true)
            )
            return (page.items, page.page)
        }
    }

    func watchlist() async throws -> [SiloWireCatalogItem] {
        try await collectPages { cursor in
            var query: [String: String] = ["limit": "100"]
            if let cursor { query["cursor"] = cursor }
            let page: SiloWireCatalogItemPage = try await SiloWireHTTP.get(
                "/api/v2/watchlist",
                query: query,
                session: try await session(requiresProfile: true)
            )
            return (page.items, page.page)
        }
    }

    func seasons(seriesID: String) async throws -> [SiloWireSeason] {
        let escaped = pathSegment(seriesID)
        return try await collectPages { cursor in
            var query: [String: String] = [:]
            if let cursor { query["cursor"] = cursor }
            let page: SiloWireSeasonPage = try await SiloWireHTTP.get(
                "/api/v2/catalog/series/\(escaped)/seasons",
                query: query,
                session: try await session(requiresProfile: true)
            )
            return (page.items, page.page)
        }
    }

    func episodes(seriesID: String, seasonNumber: Int) async throws -> [SiloWireEpisode] {
        let escaped = pathSegment(seriesID)
        return try await collectPages { cursor in
            var query: [String: String] = [:]
            if let cursor { query["cursor"] = cursor }
            let page: SiloWireEpisodePage = try await SiloWireHTTP.get(
                "/api/v2/catalog/series/\(escaped)/seasons/\(seasonNumber)/episodes",
                query: query,
                session: try await session(requiresProfile: true)
            )
            return (page.items, page.page)
        }
    }

    func watchDetail(id: String) async throws -> SiloWireWatchDetail {
        let escaped = pathSegment(id)
        return try await SiloWireHTTP.get(
            "/api/v2/watch/\(escaped)",
            session: try await session(requiresProfile: true)
        )
    }

    func dismissContinueWatching(itemID: String, progressUpdatedAt: String) async throws {
        let escaped = pathSegment(itemID)
        let body = SiloWireHomeDismissal(progressUpdatedAt: progressUpdatedAt, seriesId: nil)
        try await SiloWireHTTP.putJSON(
            "/api/v2/home/dismissals/continue_watching/\(escaped)",
            body: body,
            session: try await session(requiresProfile: true)
        )
    }

    func dismissNextUp(itemID: String, seriesID: String) async throws {
        let escaped = pathSegment(itemID)
        let body = SiloWireHomeDismissal(progressUpdatedAt: nil, seriesId: seriesID)
        try await SiloWireHTTP.putJSON(
            "/api/v2/home/dismissals/next_up/\(escaped)",
            body: body,
            session: try await session(requiresProfile: true)
        )
    }

    // MARK: - Internals

    private func session(requiresProfile: Bool) async throws -> SiloWireSession {
        let serverURL = await tokens.getServerUrl()
        guard !serverURL.isEmpty else { throw SiloWireHTTPError.missingServerURL }
        guard let token = await tokens.getAccessToken(), !token.isEmpty else {
            throw SiloWireHTTPError.missingAccessToken
        }
        let profileID = await tokens.getProfileId()
        if requiresProfile, (profileID == nil || profileID?.isEmpty == true) {
            throw SiloWireHTTPError.badStatus(code: 400, body: "profile required")
        }
        return SiloWireSession(
            serverURL: serverURL,
            accessToken: token,
            profileID: profileID,
            profileToken: await tokens.getProfileToken()
        )
    }

    private func pathSegment(_ raw: String) -> String {
        raw.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? raw
    }

    private func collectPages<Item>(
        maxPages: Int = 50,
        _ fetch: (String?) async throws -> (items: [Item], page: SiloWirePageInfo?)
    ) async throws -> [Item] {
        var all: [Item] = []
        var cursor: String? = nil
        for _ in 0..<maxPages {
            let (items, page) = try await fetch(cursor)
            all.append(contentsOf: items)
            guard let page, page.hasMore, let next = page.nextCursor, !next.isEmpty else {
                break
            }
            cursor = next
        }
        return all
    }
}
