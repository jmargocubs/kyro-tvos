import Foundation

/// Clean-room Silo Server catalog client used by ``SiloMediaServerAdapter``.
///
/// Speaks published `/api/v2` routes from Silo's OpenAPI contract. Session
/// credentials come from ``TokenStore`` (shared persistence). This type does
/// not call ``SiloAPI`` or ``APIv2Client``.
actor SiloCatalogTransport {
    static let shared = SiloCatalogTransport()

    private let tokens: TokenStore
    /// Test seam for artwork sizing; production uses `ImageSizeCapability.shared`.
    private let imageSizes: ImageSizeCapability?
    /// Servers that advertised `box_sets` (yes only — upgraded servers re-probe).
    private var boxSetServerIds: Set<String> = []

    init(tokens: TokenStore = .shared, imageSizeCapability: ImageSizeCapability? = nil) {
        self.tokens = tokens
        self.imageSizes = imageSizeCapability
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
    /// sizing. Adapter-internal: `homeRows()` maps to `KyroHomeRow` at the boundary.
    /// tvOS does not send `item_limit` / SectionRowLimit (platform difference).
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
        let body = try SiloWireHTTP.encodeSnakeCaseBody(
            SiloWireHomeDismissal(progressUpdatedAt: progressUpdatedAt, seriesId: nil)
        )
        let wire = try await session(requiresProfile: true)
        _ = try await SiloWireHTTP.collectionExchange(
            method: "PUT",
            path: "/api/v2/home/dismissals/continue_watching/\(escaped)",
            body: body,
            expectedStatus: 204,
            session: wire
        )
    }

    func dismissNextUp(itemID: String, seriesID: String) async throws {
        let escaped = pathSegment(itemID)
        let body = try SiloWireHTTP.encodeSnakeCaseBody(
            SiloWireHomeDismissal(progressUpdatedAt: nil, seriesId: seriesID)
        )
        let wire = try await session(requiresProfile: true)
        _ = try await SiloWireHTTP.collectionExchange(
            method: "PUT",
            path: "/api/v2/home/dismissals/next_up/\(escaped)",
            body: body,
            expectedStatus: 204,
            session: wire
        )
    }

    // MARK: - Transitional catalog documents (UI still on Silo DTOs)

    /// OpenAPI `GET /api/v2/catalog/items/{id}` → `KyroItemDetail` (maps inside adapter).
    func itemDetailDocument(contentId: String, libraryId: Int? = nil) async throws -> KyroItemDetail {
        let auth = try await captureAuth()
        var query = await ImageSizeCapability.shared.requestQueryForImageRequest(.detail)
        if let libraryId { query["library_id"] = String(libraryId) }
        let escaped = pathSegment(contentId)
        let wire: APIv2CatalogRead.CatalogItemDetail = try await SiloWireHTTP.getArtworkDecoded(
            "/api/v2/catalog/items/\(escaped)",
            query: query,
            session: try await session(requiresProfile: true)
        )
        guard wire.contentId == contentId else {
            throw SiloWireHTTPError.badStatus(code: 500, body: "incomplete catalog item")
        }
        try await requireCurrentOwner(auth)
        return try SiloDomainMapping.itemDetail(from: wire)
    }

    /// OpenAPI seasons collection for a series → `KyroSeasonsPage`.
    func seasonsDocument(seriesId: String, libraryId: Int? = nil) async throws -> KyroSeasonsPage {
        let auth = try await captureAuth()
        var query = await ImageSizeCapability.shared.requestQueryForImageRequest(.seasons)
        if let libraryId { query["library_id"] = String(libraryId) }
        #if os(tvOS)
        query["include_artwork"] = "false"
        #endif
        let escaped = pathSegment(seriesId)
        let collection: APIv2CatalogReadCollection<APIv2CatalogRead.Season> =
            try await SiloWireHTTP.getArtworkDecoded(
                "/api/v2/catalog/series/\(escaped)/seasons",
                query: query,
                session: try await session(requiresProfile: true)
            )
        let seasons = try collection.completeItems()
        try await requireCurrentOwner(auth)
        let seriesID = KyroItemID(rawValue: seriesId)
        return KyroSeasonsPage(
            seasons: try seasons.map { try SiloDomainMapping.season(from: $0, seriesID: seriesID) }
        )
    }

    /// OpenAPI episodes collection for one season → `KyroEpisodesPage`.
    func episodesDocument(
        seriesId: String,
        seasonNumber: Int,
        libraryId: Int? = nil
    ) async throws -> KyroEpisodesPage {
        guard seasonNumber >= 0 else {
            throw SiloWireHTTPError.badStatus(code: 400, body: "invalid season number")
        }
        let auth = try await captureAuth()
        var query = await ImageSizeCapability.shared.requestQueryForImageRequest(.episodes)
        if let libraryId { query["library_id"] = String(libraryId) }
        let escaped = pathSegment(seriesId)
        let collection: APIv2CatalogReadCollection<APIv2CatalogRead.Episode> =
            try await SiloWireHTTP.getArtworkDecoded(
                "/api/v2/catalog/series/\(escaped)/seasons/\(seasonNumber)/episodes",
                query: query,
                session: try await session(requiresProfile: true)
            )
        let episodes = try collection.completeItems()
        try await requireCurrentOwner(auth)
        let seriesID = KyroItemID(rawValue: seriesId)
        return KyroEpisodesPage(
            episodes: try episodes.map { try SiloDomainMapping.episode(from: $0, seriesID: seriesID) }
        )
    }

    /// OpenAPI `GET /api/v2/watch/{id}` with track-selection settlement → `KyroWatchDetail`.
    /// Maps OpenAPI → Kyro first; settlement folds unsaved prefs onto Kyro.
    func watchDetailDocument(contentId: String, libraryId: Int? = nil) async throws -> KyroWatchDetail {
        let auth = try await captureAuth()
        let artwork = await ImageSizeCapability.shared.requestQueryForImageRequest(.watch)
        let read: () async throws -> KyroWatchDetail = {
            var query = artwork
            if let libraryId { query["library_id"] = String(libraryId) }
            let escaped = self.pathSegment(contentId)
            let wire: APIv2CatalogRead.WatchDetail = try await SiloWireHTTP.getArtworkDecoded(
                "/api/v2/watch/\(escaped)",
                query: query,
                session: try await self.session(requiresProfile: true)
            )
            return try SiloDomainMapping.watchDetail(from: wire)
        }
        let settled = try await TrackSelectionPersistence.settledRead(owner: auth, read: read)
        try await requireCurrentOwner(auth)
        return settled
    }

    /// OpenAPI `GET /api/v2/library/{id}/sections` → library shelves document.
    /// tvOS omits `item_limit` / SectionRowLimit (same as homeSectionsDocument).
    func librarySectionsDocument(libraryId: Int) async throws -> APIv2LibrarySectionsRead {
        let auth = try await captureAuth()
        let wireSession = try await session(requiresProfile: true)
        let query = await ImageSizeCapability.shared.requestQueryForImageRequest(.shelves)
        let path = "/api/v2/library/\(libraryId)/sections"
        let response = try await SiloWireHTTP.getSectionsResponse(
            path, query: query, session: wireSession
        )
        try await requireCurrentOwner(auth)
        return APIv2LibrarySectionsRead(
            libraryId: libraryId,
            auth: auth,
            response: response
        )
    }

    /// First page of a catalog list (browse / history / person / collection / …).
    /// Maps OpenAPI wire → Kyro at the transport boundary (no app-tree `CatalogListPage`).
    func catalogPageDocument(_ query: APIv2CatalogQuery) async throws -> KyroCatalogListPage {
        var query = query
        if query.artwork.isEmpty {
            query.artwork = await ImageSizeCapability.shared.requestQueryForImageRequest(.cards)
        }
        let auth = try await captureAuth()
        let page = try await fetchCatalogPage(
            query: query,
            operation: query.preferredOperation,
            cursor: nil,
            seen: [],
            auth: auth
        )
        try await requireCurrentOwner(auth)
        return page
    }

    /// Next catalog page, or a fresh first page when the cursor is dead.
    func nextCatalogPageDocument(_ continuation: APIv2CatalogContinuation) async throws -> KyroCatalogListPage {
        let page: KyroCatalogListPage
        do {
            page = try await fetchCatalogPage(
                query: continuation.query,
                operation: continuation.operation,
                cursor: continuation.cursor,
                seen: continuation.seen,
                auth: continuation.auth
            )
        } catch where isDeadCatalogCursor(error) {
            page = try await fetchCatalogPage(
                query: continuation.query,
                operation: continuation.operation,
                cursor: nil,
                seen: [],
                auth: continuation.auth,
                startsOver: true
            )
        }
        try await requireCurrentOwner(continuation.auth)
        return page
    }

    // MARK: - Collections reads (library tab / personal list / personal items)

    /// OpenAPI `GET /api/v2/library/{id}/collections` → `LibraryCollectionsResponse`.
    func libraryCollectionsDocument(libraryId: Int) async throws -> LibraryCollectionsResponse {
        let auth = try await captureAuth()
        let id = String(libraryId)
        let escaped = pathSegment(id)
        let tab: APIv2LibraryCollectionTab = try await SiloWireHTTP.getArtworkDecoded(
            "/api/v2/library/\(escaped)/collections",
            session: try await session(requiresProfile: true)
        )
        guard tab.libraryId == id else {
            throw APIv2Error.incompleteCatalogRead
        }
        try await requireCurrentOwner(auth)
        return LibraryCollectionsResponse(tab)
    }

    /// OpenAPI `GET /api/v2/collections` → personal collections page document.
    func personalCollectionsDocument() async throws -> CollectionsResponse {
        let auth = try await captureAuth()
        let list: APIv2PersonalCollections = try await SiloWireHTTP.getArtworkDecoded(
            "/api/v2/collections",
            session: try await session(requiresProfile: true)
        )
        guard list.page?.hasMore != true else {
            throw APIv2Error.incompleteCollection
        }
        try await requireCurrentOwner(auth)
        return CollectionsResponse(collections: list.items, groups: list.groups)
    }

    /// Personal collection cards via catalog pages (`source=user_collection`).
    /// Returns a Kyro document; wire `BrowseItem` pages are mapped at fetch.
    func collectionItemsDocument(collectionId: String) async throws -> KyroCatalogDocument {
        var query = APIv2CatalogQuery()
        query.source = "user_collection"
        query.collectionId = collectionId
        query.artwork = await ImageSizeCapability.shared.requestQueryForImageRequest(.cards)
        var page = try await catalogPageDocument(query)
        var items = page.items
        for pageNumber in 1...100 {
            guard let continuation = page.continuation else {
                return KyroCatalogDocument(
                    items: items,
                    total: items.count,
                    totalExact: true,
                    hasMore: false
                )
            }
            guard pageNumber < 100 else { throw APIv2Error.incompleteCollection }
            page = try await nextCatalogPageDocument(continuation)
            items.append(contentsOf: page.items)
        }
        throw APIv2Error.incompleteCollection
    }

    // MARK: - Collections mutations (OpenAPI personal collections editor)

    /// `GET /api/v2/collections/capabilities`.
    func collectionCapabilities() async throws -> APIv2CollectionCapabilities {
        let auth = try await captureAuth()
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "GET",
            path: "/api/v2/collections/capabilities",
            expectedStatus: 200,
            session: wire
        )
        try await requireCurrentOwner(auth)
        return try SiloWireHTTP.decodeArtwork(
            APIv2CollectionCapabilities.self, data: raw.data, responseURL: raw.url
        )
    }

    /// `POST /api/v2/collections` → `201` (non-retryable).
    func createCollection(name: String) async throws -> UserCollection {
        let auth = try await captureAuth()
        let body = try SiloWireHTTP.encodeCollectionBody(
            CreateCollectionRequest(name: name, collectionType: "manual")
        )
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "POST",
            path: "/api/v2/collections",
            body: body,
            expectedStatus: 201,
            session: wire
        )
        try await requireCurrentOwner(auth)
        return try SiloWireHTTP.decodeArtwork(
            UserCollection.self, data: raw.data, responseURL: raw.url
        )
    }

    /// `POST /api/v2/collections/groups` → `201` (non-retryable).
    func createCollectionGroup(name: String) async throws -> CollectionGroup {
        let auth = try await captureAuth()
        let body = try SiloWireHTTP.encodeCollectionBody(CollectionGroupNameBody(name: name))
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "POST",
            path: "/api/v2/collections/groups",
            body: body,
            expectedStatus: 201,
            session: wire
        )
        try await requireCurrentOwner(auth)
        return try SiloWireHTTP.decodeArtwork(
            CollectionGroup.self, data: raw.data, responseURL: raw.url
        )
    }

    /// Canonical collection + strong `ETag` for a later edit.
    func collectionEditor(id: String) async throws -> CollectionEditor<UserCollection> {
        try await editorRead(id: id, under: "/api/v2/collections/")
    }

    /// Canonical group + strong `ETag` for a later edit.
    func collectionGroupEditor(id: String) async throws -> CollectionEditor<CollectionGroup> {
        try await editorRead(id: id, under: "/api/v2/collections/groups/")
    }

    /// `PATCH` with `If-Match`; `nil` group clears membership (JSON `null`).
    func moveCollection(
        _ version: CollectionEditVersion,
        toGroupId groupId: String?
    ) async throws -> UserCollection {
        try await requireCurrentOwner(version.auth)
        let body = try SiloWireHTTP.encodeCollectionBody(
            UpdateUserCollectionGroupBody(groupId: groupId)
        )
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "PATCH",
            path: version.path,
            body: body,
            ifMatch: version.etag,
            expectedStatus: 200,
            session: wire
        )
        try await requireCurrentOwner(version.auth)
        return try SiloWireHTTP.decodeArtwork(
            UserCollection.self, data: raw.data, responseURL: raw.url
        )
    }

    func renameCollectionGroup(
        _ version: CollectionEditVersion,
        name: String
    ) async throws -> CollectionGroup {
        try await requireCurrentOwner(version.auth)
        let body = try SiloWireHTTP.encodeCollectionBody(CollectionGroupNameBody(name: name))
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "PATCH",
            path: version.path,
            body: body,
            ifMatch: version.etag,
            expectedStatus: 200,
            session: wire
        )
        try await requireCurrentOwner(version.auth)
        return try SiloWireHTTP.decodeArtwork(
            CollectionGroup.self, data: raw.data, responseURL: raw.url
        )
    }

    /// `DELETE` with `If-Match` → `204`.
    func deleteCollection(_ version: CollectionEditVersion) async throws {
        try await requireCurrentOwner(version.auth)
        let wire = try await session(requiresProfile: true)
        _ = try await SiloWireHTTP.collectionExchange(
            method: "DELETE",
            path: version.path,
            ifMatch: version.etag,
            expectedStatus: 204,
            session: wire
        )
        try await requireCurrentOwner(version.auth)
    }

    func deleteCollectionGroup(_ version: CollectionEditVersion) async throws {
        try await requireCurrentOwner(version.auth)
        let wire = try await session(requiresProfile: true)
        _ = try await SiloWireHTTP.collectionExchange(
            method: "DELETE",
            path: version.path,
            ifMatch: version.etag,
            expectedStatus: 204,
            session: wire
        )
        try await requireCurrentOwner(version.auth)
    }

    private func editorRead<Value: Decodable & Identifiable>(
        id: String,
        under prefix: String
    ) async throws -> CollectionEditor<Value> where Value.ID == String {
        let auth = try await captureAuth()
        let path = prefix + pathSegment(id)
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "GET",
            path: path,
            expectedStatus: 200,
            session: wire
        )
        let tag = try SiloWireHTTP.strongEntityTag(raw.header("ETag"))
        let value = try SiloWireHTTP.decodeArtwork(Value.self, data: raw.data, responseURL: raw.url)
        guard value.id == id else { throw APIv2Error.incompleteCollection }
        try await requireCurrentOwner(auth)
        return CollectionEditor(
            value: value,
            version: CollectionEditVersion(path: path, etag: tag, auth: auth)
        )
    }

    // MARK: - Household profiles (OpenAPI /api/v2/profiles)

    /// `GET /api/v2/profiles` — account-scoped; clears `X-Profile-Id`.
    func householdProfileList() async throws -> HouseholdProfileList {
        let auth = try await captureAuth()
        let wire = try await session(requiresProfile: false, clearProfileID: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "GET",
            path: "/api/v2/profiles",
            expectedStatus: 200,
            session: wire
        )
        let collection = try SiloWireHTTP.decodeArtwork(
            APIv2ProfileCollection.self, data: raw.data, responseURL: raw.url
        )
        let rows = try collection.completeItems()
        guard Set(rows.map(\.id)).count == rows.count else {
            throw APIv2Error.incompleteCollection
        }
        try await requireCurrentOwner(auth)
        // tvOS HouseholdProfileList has no maxProfiles (iOS-only field).
        return HouseholdProfileList(
            profiles: rows.map(\.asUserProfile),
            requestsAllowedSupported: collection.requestsAllowedSupported == true
        )
    }

    func listProfiles() async throws -> [UserProfile] {
        try await householdProfileList().profiles
    }

    /// `POST /api/v2/profiles/{id}/verify-pin`. Wrong PIN is 200 `valid:false`;
    /// lockout is 429 with `Retry-After`.
    func verifyProfileSelection(profileId: String, pin: String?) async throws -> String? {
        guard let pin, !pin.isEmpty else { return nil }
        let auth = try await captureAuth()
        let body = try SiloWireHTTP.encodeSnakeCaseBody(VerifyPinRequest(pin: pin))
        let path = "/api/v2/profiles/\(pathSegment(profileId))/verify-pin"
        let wire = try await session(requiresProfile: false)
        let raw = try await SiloWireHTTP.exchange(
            method: "POST", path: path, body: body, session: wire
        )
        if raw.statusCode == 429 {
            throw ProfileTransitionError.pinLockedOut(
                retryAfter: raw.header("Retry-After").flatMap(TimeInterval.init)
            )
        }
        guard raw.statusCode == 200 else {
            throw SiloWireHTTP.mapStatusFailure(raw)
        }
        let response = try SiloWireHTTP.decodeArtwork(
            VerifyPinResponse.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        guard response.valid else {
            throw ProfileTransitionError.incorrectPIN
        }
        return response.profileToken
    }

    /// `POST /api/v2/profiles` → `201` (non-retryable).
    func createProfile(
        name: String,
        avatarEmoji: String?,
        pin: String?,
        isChild: Bool,
        maxContentRating: String? = nil,
        libraryRestrictionsEnabled: Bool = false,
        allowedLibraryIds: [Int] = [],
        requestsAllowed: Bool? = nil
    ) async throws -> UserProfile {
        guard allowedLibraryIds.allSatisfy({ $0 > 0 }) else {
            throw APIv2Error.invalidCatalogQuery
        }
        let auth = try await captureAuth()
        let wireBody = APIv2ProfileCreate(
            name: name,
            avatar: avatarEmoji,
            pin: pin,
            isChild: isChild,
            maxContentRating: maxContentRating,
            libraryRestrictionsEnabled: libraryRestrictionsEnabled,
            allowedLibraryIds: allowedLibraryIds.map(String.init),
            requestsAllowed: requestsAllowed
        )
        let body = try SiloWireHTTP.encodeSnakeCaseBody(wireBody)
        // Match APIv2Client.createHouseholdProfile: namesProfile defaults true
        // (send active profile when present; empty X-Profile-Id only when none).
        let wire = try await session(requiresProfile: false)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "POST",
            path: "/api/v2/profiles",
            body: body,
            expectedStatus: 201,
            session: wire
        )
        let row = try SiloWireHTTP.decodeArtwork(
            APIv2Profile.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return row.asUserProfile
    }

    /// `PATCH /api/v2/profiles/{id}` (non-retryable); only the active profile.
    func updateProfile(profileId: String, body: UpdateProfileBody) async throws {
        let auth = try await captureAuth()
        guard profileId == auth.profileId else {
            throw HTTPError.requestIdentityChanged
        }
        let patch = body.asAPIv2Patch
        let payload = try SiloWireHTTP.encodeSnakeCaseBody(patch)
        let path = "/api/v2/profiles/\(pathSegment(profileId))"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "PATCH",
            path: path,
            body: payload,
            expectedStatus: 200,
            session: wire
        )
        let profile = try SiloWireHTTP.decodeArtwork(
            APIv2Profile.self, data: raw.data, responseURL: raw.url
        )
        guard profile.id == profileId else {
            throw APIv2Error.incompleteCatalogRead
        }
        try await requireCurrentOwner(auth)
    }

    // MARK: - Catalog person

    /// `GET /api/v2/catalog/people/{id}`.
    func person(id: String) async throws -> KyroPerson {
        let auth = try await captureAuth()
        let path = "/api/v2/catalog/people/\(pathSegment(id))"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "GET",
            path: path,
            expectedStatus: 200,
            session: wire
        )
        let catalog = try SiloWireHTTP.decodeArtwork(
            APIv2CatalogRead.Person.self, data: raw.data, responseURL: raw.url
        )
        guard catalog.id == id else {
            throw APIv2Error.incompleteCatalogRead
        }
        try await requireCurrentOwner(auth)
        return SiloDomainMapping.person(from: catalog)
    }

    /// `POST /api/v2/catalog/people/{id}/refresh` → `202` (non-retryable).
    func refreshPerson(id: String) async throws {
        let auth = try await captureAuth()
        let path = "/api/v2/catalog/people/\(pathSegment(id))/refresh"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "POST",
            path: path,
            expectedStatus: 202,
            session: wire
        )
        struct Queued: Decodable { let status: String; let personId: String }
        let body = try SiloWireHTTP.decodeArtwork(Queued.self, data: raw.data, responseURL: raw.url)
        guard body.status == "queued", body.personId == id else {
            throw APIv2Error.incompleteCatalogRead
        }
        try await requireCurrentOwner(auth)
    }

    // MARK: - Box sets

    /// `GET /api/v2/catalog/box-sets/{id}`.
    func boxSet(id: String, libraryId: Int) async throws -> CatalogBoxSetDetail {
        let auth = try await captureAuth()
        var query = await imageRequestQuery(.detail)
        query["library_id"] = String(libraryId)
        let path = "/api/v2/catalog/box-sets/\(pathSegment(id))"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET", path: path, query: query, session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let detail = try SiloWireHTTP.decodeArtwork(
            CatalogBoxSetDetail.self, data: raw.data, responseURL: raw.url
        )
        guard detail.boxSet.id == id else { throw APIv2Error.incompleteCatalogRead }
        try await requireCurrentOwner(auth)
        return detail
    }

    /// Box set for a movie, or nil when none / server lacks `box_sets` / 404.
    func itemBoxSet(contentId: String, libraryId: Int?) async throws -> CatalogBoxSetDetail? {
        let auth = try await captureAuth()
        guard try await serverHasBoxSets(auth) else { return nil }
        var query = await imageRequestQuery(.detail)
        if let libraryId { query["library_id"] = String(libraryId) }
        let path = "/api/v2/catalog/items/\(pathSegment(contentId))/box-set"
        let wire = try await session(requiresProfile: true)
        let detail: CatalogBoxSetDetail?
        do {
            let raw = try await SiloWireHTTP.exchange(
                method: "GET", path: path, query: query, session: wire
            )
            guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
            detail = try SiloWireHTTP.decodeArtwork(
                CatalogItemBoxSet.self, data: raw.data, responseURL: raw.url
            ).boxSet
        } catch let error as APIv2Error {
            switch error {
            case .serverUpdateRequired, .httpStatus(404): detail = nil
            case .problem(let problem) where problem.status == 404: detail = nil
            default: throw error
            }
        }
        try await requireCurrentOwner(auth)
        return detail
    }

    /// `GET /api/v2/catalog/box-sets?q=…`.
    func searchBoxSets(query: String, limit: Int) async throws -> [CatalogBoxSet] {
        let auth = try await captureAuth()
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET",
            path: "/api/v2/catalog/box-sets",
            query: ["q": query, "limit": String(limit)],
            session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let list = try SiloWireHTTP.decodeArtwork(
            CatalogBoxSetList.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return list.items
    }

    // MARK: - Trailers / theme songs / discover / calendar

    /// `POST …/trailers/refresh` — queued (202) / cooldown / disabled (200).
    func requestTrailersRefresh(contentId: String) async throws -> TrailerRefreshResponse {
        let auth = try await captureAuth()
        let path = "/api/v2/catalog/items/\(pathSegment(contentId))/trailers/refresh"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "POST", path: path, session: wire
        )
        guard raw.statusCode == 200 || raw.statusCode == 202 else {
            throw SiloWireHTTP.mapStatusFailure(raw)
        }
        let response = try SiloWireHTTP.decodeArtwork(
            TrailerRefreshResponse.self, data: raw.data, responseURL: raw.url
        )
        guard (raw.statusCode == 202 && response.status == "queued") ||
              (raw.statusCode == 200 && ["cooldown", "disabled"].contains(response.status)) else {
            throw APIv2Error.incompleteCatalogRead
        }
        try await requireCurrentOwner(auth)
        return response
    }

    /// `GET /api/v2/catalog/themes/capabilities`.
    func themeSongsCapability() async throws -> APIv2ThemeSongsCapability {
        let auth = try await captureAuth()
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "GET",
            path: "/api/v2/catalog/themes/capabilities",
            expectedStatus: 200,
            session: wire
        )
        let capability = try SiloWireHTTP.decodeArtwork(
            APIv2ThemeSongsCapability.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return capability
    }

    /// `POST …/themes/{themeId}/playback` → short-lived audio grant.
    func themePlayback(ownerId: String, themeId: String) async throws -> ThemeMusicGrant {
        let auth = try await captureAuth()
        let formats = AppleDecodeCapabilities.themeAudioFormats.map {
            APIv2ThemeAudioFormat(container: $0.container, audioCodec: $0.codec)
        }
        struct ThemePlaybackBody: Encodable {
            let acceptedFormats: [APIv2ThemeAudioFormat]
        }
        let body = try SiloWireHTTP.encodeSnakeCaseBody(ThemePlaybackBody(acceptedFormats: formats))
        let path = "/api/v2/catalog/items/\(pathSegment(ownerId))/themes/\(pathSegment(themeId))/playback"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "POST",
            path: path,
            body: body,
            expectedStatus: 200,
            session: wire
        )
        let playback = try SiloWireHTTP.decodeArtwork(
            APIv2ThemePlayback.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        guard let url = Self.themeAudioURL(playback.url, serverURL: await currentServerURL()) else {
            throw APIv2Error.unsupportedCatalogReadValue
        }
        return ThemeMusicGrant(url: url, isConverted: playback.delivery == "converted")
    }

    /// Discover shelves → wire `SectionsResponse` (adapter maps to Kyro rows).
    /// tvOS `ResolvedSection` has no `titleKey` / `titleArgs` (iOS AppLanguage).
    func recommendationsDiscover() async throws -> SectionsResponse {
        let auth = try await captureAuth()
        let query = await imageRequestQuery(.shelves, slotWidthsOnly: true)
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET",
            path: "/api/v2/recommendations/discover",
            query: query,
            session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let collection = try SiloWireHTTP.decodeArtwork(
            APIv2CatalogReadCollection<APIv2DiscoverRow>.self,
            data: raw.data,
            responseURL: raw.url
        )
        let rows = try collection.completeItems()
        guard rows.allSatisfy({ row in
            Set(row.items.map(\.contentId)).count == row.items.count &&
                row.items.allSatisfy { !$0.contentId.isEmpty }
        }) else {
            throw APIv2Error.incompleteCatalogRead
        }
        let sections = rows.enumerated().map { index, row -> ResolvedSection in
            ResolvedSection(
                id: "discover_\(index)_\(row.type)",
                sectionType: row.type,
                title: row.title,
                featured: false,
                itemLimit: row.items.count,
                totalCount: row.items.count,
                isCustom: false,
                customized: false,
                items: row.items
            )
        }
        try await requireCurrentOwner(auth)
        return SectionsResponse(sections: sections)
    }

    /// `GET /api/v2/calendar`.
    func calendarEvents(
        start: String,
        end: String,
        filter: String,
        timezone: String
    ) async throws -> CalendarResponse {
        let auth = try await captureAuth()
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET",
            path: "/api/v2/calendar",
            query: [
                "start": start,
                "end": end,
                "filter": filter,
                "timezone": timezone,
            ],
            session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let response = try SiloWireHTTP.decodeArtwork(
            CalendarResponse.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return response
    }

    // MARK: - Catalog letters / filters / people / search features

    /// Letter index for a title-ordered browse, or nil when the server has none.
    func catalogLetters(_ query: APIv2CatalogQuery) async throws -> APIv2CatalogLetters? {
        let auth = try await captureAuth()
        let body = try SiloWireHTTP.encodeSnakeCaseBody(APIv2CatalogLettersQuery(query))
        let wire = try await session(requiresProfile: true)
        let letters: APIv2CatalogLetters
        do {
            let raw = try await SiloWireHTTP.exchange(
                method: "POST",
                path: "/api/v2/catalog/letters",
                body: body,
                session: wire
            )
            guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
            letters = try SiloWireHTTP.decodeArtwork(
                APIv2CatalogLetters.self, data: raw.data, responseURL: raw.url
            )
        } catch let error as APIv2Error {
            switch error {
            case .serverUpdateRequired, .httpStatus(404), .httpStatus(405), .httpStatus(501):
                return nil
            case .problem(let problem) where [404, 405, 501].contains(problem.status):
                return nil
            default: throw error
            }
        }
        try await requireCurrentOwner(auth)
        return letters
    }

    /// Facet vocabulary for one library (or all). `includeTechnical == false`
    /// asks the server to skip file-derived facets.
    func catalogFilters(libraryId: Int?, includeTechnical: Bool = true) async throws -> APIv2CatalogFilters {
        let auth = try await captureAuth()
        var query: [String: String] = [:]
        if let libraryId { query["library_id"] = String(libraryId) }
        if !includeTechnical { query["skip_technical"] = "true" }
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET",
            path: "/api/v2/catalog/filters",
            query: query,
            session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let filters = try SiloWireHTTP.decodeArtwork(
            APIv2CatalogFilters.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return filters
    }

    /// People matching `query` for the acting profile (exact names first).
    func searchPeople(query: String, mediaScope: String?, limit: Int) async throws -> [KyroPerson] {
        let auth = try await captureAuth()
        var params: [String: String] = ["q": query, "limit": String(limit)]
        if let mediaScope { params["media_scope"] = mediaScope }
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET",
            path: "/api/v2/catalog/people",
            query: params,
            session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let collection = try SiloWireHTTP.decodeArtwork(
            APIv2CatalogReadCollection<APIv2CatalogRead.Person>.self,
            data: raw.data,
            responseURL: raw.url
        )
        guard await tokens.currentOrdinaryRequestAuth(matchingIdentityOf: auth) != nil else {
            throw HTTPError.requestIdentityChanged
        }
        return collection.items.map { SiloDomainMapping.person(from: $0) }
    }

    /// Search features this server offers; empty features on 404 / update-required.
    func catalogSearchFeatures() async throws -> CatalogSearchFeatures {
        try await catalogSearchFeatures(auth: try await captureAuth())
    }

    // MARK: - Ratings / home / images / user

    /// Shown rating sources; empty when the capability is not available.
    func shownRatingSources() async throws -> Set<String> {
        let auth = try await captureAuth()
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "GET",
            path: "/api/v2/capabilities/ratings",
            expectedStatus: 200,
            session: wire
        )
        struct RatingsCapability: Decodable {
            struct Source: Decodable { let source: String }
            let state: String
            let sources: [Source]?
        }
        let capability = try SiloWireHTTP.decodeArtwork(
            RatingsCapability.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        guard capability.state == "available" else { return [] }
        return Set((capability.sources ?? []).map(\.source))
    }

    /// Server `section_item_limit_max`; nil max when the route is absent (404).
    func homeSectionItemLimitMax() async throws -> (serverID: String, max: Int?) {
        let auth = try await captureAuth()
        do {
            let wire = try await session(requiresProfile: true)
            let raw = try await SiloWireHTTP.exchange(
                method: "GET",
                path: "/api/v2/home/capabilities",
                session: wire
            )
            guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
            let capabilities = try SiloWireHTTP.decodeArtwork(
                APIv2HomeCapabilities.self, data: raw.data, responseURL: raw.url
            )
            return (auth.account.serverId, capabilities.sectionItemLimitMax)
        } catch let error as APIv2Error {
            switch error {
            case .serverUpdateRequired, .httpStatus(404):
                return (auth.account.serverId, nil)
            case .problem(let problem) where problem.status == 404:
                return (auth.account.serverId, nil)
            default: throw error
            }
        }
    }

    /// `GET /api/v2/images/capabilities`. Maps 404 to `HTTPError.http` like SiloAPI.
    func imageSizeCapability() async throws -> ImageSizeCapabilityResponse {
        let wire = try await session(requiresProfile: false)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET",
            path: "/api/v2/images/capabilities",
            session: wire
        )
        if raw.statusCode == 404 {
            let body = String(data: raw.data, encoding: .utf8)
            throw HTTPError.http(statusCode: 404, body: body)
        }
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        return try SiloWireHTTP.decodeArtwork(
            ImageSizeCapabilityResponse.self, data: raw.data, responseURL: raw.url
        )
    }

    /// `GET /api/v2/account/me` → transitional `UserInfo`.
    func currentUser() async throws -> UserInfo {
        let account = try await accountMe()
        return UserInfo(
            id: account.id,
            username: account.username,
            isAdmin: account.role?.lowercased() == "admin"
        )
    }

    // MARK: - Trickplay

    /// Seek-bar previews for one of `contentId`'s files.
    func watchTrickplay(contentId: String, fileId: Int) async throws -> ServerTrickplay {
        let auth = try await captureAuth()
        let path = "/api/v2/watch/\(pathSegment(contentId))/trickplay"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET",
            path: path,
            query: ["file_id": String(fileId)],
            session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let wireDoc = try SiloWireHTTP.decodeArtwork(
            APIv2CatalogRead.WatchTrickplay.self, data: raw.data, responseURL: raw.url
        )
        let manifest = try ServerTrickplay(v2: wireDoc)
        try await requireCurrentOwner(auth)
        return manifest
    }

    // MARK: - Shuffle

    func shuffleCapability() async throws -> APIv2ShuffleCapability {
        let auth = try await captureAuth()
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.collectionExchange(
            method: "GET",
            path: "/api/v2/shuffles/capabilities",
            expectedStatus: 200,
            session: wire
        )
        return try SiloWireHTTP.decodeArtwork(
            APIv2ShuffleCapability.self, data: raw.data, responseURL: raw.url
        )
    }

    /// `POST /api/v2/shuffles` → `201` (non-retryable once).
    func createShuffle(scope: ShuffleScopeRequest) async throws -> APIv2Shuffle {
        let auth = try await mutationAuth()
        let artwork = await imageRequestQuery(.shuffle)
        let body = try SiloWireHTTP.encodeSnakeCaseBody(CreateShuffleWireBody(scope: scope))
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "POST",
            path: "/api/v2/shuffles",
            body: body,
            query: artwork,
            session: wire
        )
        guard raw.statusCode == 201 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let shuffle = try SiloWireHTTP.decodeArtwork(
            APIv2Shuffle.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return shuffle
    }

    func shuffle(id: String) async throws -> APIv2Shuffle {
        let auth = try await captureAuth()
        let artwork = await imageRequestQuery(.shuffle)
        let path = "/api/v2/shuffles/\(pathSegment(id))"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET", path: path, query: artwork, session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let shuffle = try SiloWireHTTP.decodeArtwork(
            APIv2Shuffle.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return shuffle
    }

    func advanceShuffle(id: String, fromContentId: String) async throws -> APIv2Shuffle {
        let auth = try await mutationAuth()
        let artwork = await imageRequestQuery(.shuffle)
        let body = try SiloWireHTTP.encodeSnakeCaseBody(
            AdvanceShuffleWireBody(fromContentId: fromContentId)
        )
        let path = "/api/v2/shuffles/\(pathSegment(id))/advance"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "POST", path: path, body: body, query: artwork, session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let shuffle = try SiloWireHTTP.decodeArtwork(
            APIv2Shuffle.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return shuffle
    }

    func skipShuffleItem(id: String, nextContentId: String) async throws -> APIv2Shuffle {
        let auth = try await mutationAuth()
        let artwork = await imageRequestQuery(.shuffle)
        let body = try SiloWireHTTP.encodeSnakeCaseBody(
            SkipShuffleWireBody(nextContentId: nextContentId)
        )
        let path = "/api/v2/shuffles/\(pathSegment(id))/skip"
        let wire = try await session(requiresProfile: true)
        let raw = try await SiloWireHTTP.exchange(
            method: "POST", path: path, body: body, query: artwork, session: wire
        )
        guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
        let shuffle = try SiloWireHTTP.decodeArtwork(
            APIv2Shuffle.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return shuffle
    }

    func deleteShuffle(id: String) async throws {
        let auth = try await mutationAuth()
        let path = "/api/v2/shuffles/\(pathSegment(id))"
        let wire = try await session(requiresProfile: true)
        _ = try await SiloWireHTTP.collectionExchange(
            method: "DELETE",
            path: path,
            expectedStatus: 204,
            session: wire
        )
        try await requireCurrentOwner(auth)
    }

    // MARK: - Settings (`/api/v2/settings*`)

    /// Contract capabilities; typed result (upgrade / unavailable / failed).
    func getContractCapabilities(
        requestIdentity: HTTPRequestIdentity? = nil
    ) async -> SettingsCapabilitiesResult {
        do {
            let auth = try await captureAuth()
            try requireSettingsIdentity(requestIdentity, matches: profileIdentity(auth))
            let wire = try await session(requiresProfile: false)
            let raw = try await SiloWireHTTP.exchange(
                method: "GET",
                path: "/api/v2/settings/contract/capabilities",
                session: wire
            )
            try throwSettingsStatusIfNeeded(raw)
            let capabilities = try SiloWireHTTP.decodeArtwork(
                APIv2SettingsContractCapabilities.self, data: raw.data, responseURL: raw.url
            )
            try await requireCurrentOwner(auth)
            if capabilities.isAvailable {
                return capabilities.predatesMinimumRevision ? .serverUpgradeRequired : .available(capabilities)
            }
            return capabilities.state == "unsupported" ? .serverUpgradeRequired : .unavailable
        } catch {
            let mapped = SettingsAPIError.from(error)
            return mapped == .serverUpgradeRequired ? .serverUpgradeRequired : .failed(mapped)
        }
    }

    /// Server-wide card overlay config (profile optional).
    func overlayConfig(requestIdentity: HTTPRequestIdentity? = nil) async throws -> APIv2OverlayConfig {
        let auth = try await captureAuth()
        try requireSettingsIdentity(requestIdentity, matches: profileIdentity(auth))
        let wire = try await session(requiresProfile: false)
        let raw = try await SiloWireHTTP.exchange(
            method: "GET",
            path: "/api/v2/settings/overlay-config",
            session: wire
        )
        try throwSettingsStatusIfNeeded(raw)
        let config = try SiloWireHTTP.decodeArtwork(
            APIv2OverlayConfig.self, data: raw.data, responseURL: raw.url
        )
        try await requireCurrentOwner(auth)
        return config
    }

    /// Effective settings for the acting profile (profile required).
    func getEffectiveValues(
        keys: [SettingKey] = [],
        libraryIds: [Int] = [],
        seriesIds: [String] = [],
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> EffectiveSettingValuesResponse {
        do {
            let auth = try await captureAuth()
            var profile = requestIdentity?.profileId
            if profile?.isEmpty ?? true {
                profile = auth.profileId
            }
            guard let profile, !profile.isEmpty else {
                throw SettingsAPIError.profileRequired
            }
            try requireSettingsIdentity(requestIdentity, matches: profileIdentity(auth, profile: profile))
            if profile != auth.profileId { throw HTTPError.requestIdentityChanged }

            var items: [URLQueryItem] = keys.map { URLQueryItem(name: "keys", value: $0.rawValue) }
            items += libraryIds.map { URLQueryItem(name: "library_ids", value: String($0)) }
            items += seriesIds.map { URLQueryItem(name: "series_ids", value: $0) }

            let wire = try await session(requiresProfile: true)
            let raw = try await SiloWireHTTP.exchange(
                method: "GET",
                path: "/api/v2/settings/values/effective",
                queryItems: items,
                session: wire
            )
            try throwSettingsStatusIfNeeded(raw)
            let decoded = try SiloWireHTTP.decodeSettingsWire(
                EffectiveSettingValuesResponse.self, data: raw.data
            )
            guard decoded.settings.allSatisfy({ $0.profileId == nil || $0.profileId == profile }) else {
                throw SettingsAPIError.transport(description: "The server resolved settings for another profile.")
            }
            guard Set(decoded.settings.map(\.key)).count == decoded.settings.count else {
                throw SettingsAPIError.transport(description: "The server resolved the same setting twice.")
            }
            guard !decoded.predatesMinimumRevision, decoded.servesAll(keys) else {
                throw SettingsAPIError.serverUpgradeRequired
            }
            try await requireCurrentOwner(auth)
            return decoded
        } catch {
            throw SettingsAPIError.from(error)
        }
    }

    @discardableResult
    func putValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        value: SettingJSONValue,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> StoredSettingValue {
        do {
            let profile = try await writeProfile(explicit: profileId ?? requestIdentity?.profileId)
            let auth = try await mutationAuth()
            guard auth.profileId == profile else { throw HTTPError.requestIdentityChanged }
            try requireSettingsIdentity(requestIdentity, matches: profileIdentity(auth, profile: profile))

            let body = try SiloWireHTTP.encodeSettingsWire(SettingValueWriteRequest(value: value))
            let wire = try await session(requiresProfile: true)
            let raw = try await SiloWireHTTP.exchange(
                method: "PUT",
                path: try settingValuePath(key),
                body: body,
                query: scope.queryItems,
                session: wire
            )
            try throwSettingsStatusIfNeeded(raw, expected: 200)
            let receipt = try settingReceipt(raw, key: key, scope: scope, profileID: profile)
            try await requireCurrentOwner(auth)
            return receipt
        } catch {
            throw SettingsAPIError.from(error, key: key.rawValue, scope: scope.scope)
        }
    }

    @discardableResult
    func putNavigationShortcutItem(
        _ item: PrimaryMenuItem,
        present: Bool,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> StoredSettingValue {
        guard item.isContractValid else {
            throw SettingsAPIError.invalidValue(message: "Shortcut item is invalid.")
        }
        if case .builtin = item {
            throw SettingsAPIError.invalidValue(message: "Built-in destinations cannot be shortcuts.")
        }
        do {
            let profile = try await writeProfile(explicit: profileId ?? requestIdentity?.profileId)
            let auth = try await mutationAuth()
            guard auth.profileId == profile else { throw HTTPError.requestIdentityChanged }
            try requireSettingsIdentity(requestIdentity, matches: profileIdentity(auth, profile: profile))

            let body = try SiloWireHTTP.encodeSettingsWire(
                NavigationShortcutMutation(item: item, present: present)
            )
            let wire = try await session(requiresProfile: true)
            let raw = try await SiloWireHTTP.exchange(
                method: "PUT",
                path: "\(try settingValuePath(.navShortcuts))/item",
                body: body,
                session: wire
            )
            try throwSettingsStatusIfNeeded(raw, expected: 200)
            let receipt = try settingReceipt(raw, key: .navShortcuts, scope: .profile, profileID: profile)
            try await requireCurrentOwner(auth)
            return receipt
        } catch {
            throw SettingsAPIError.from(error, key: SettingKey.navShortcuts.rawValue, scope: .profile)
        }
    }

    func deleteValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws {
        do {
            let profile = try await writeProfile(explicit: profileId ?? requestIdentity?.profileId)
            let auth = try await mutationAuth()
            guard auth.profileId == profile else { throw HTTPError.requestIdentityChanged }
            try requireSettingsIdentity(requestIdentity, matches: profileIdentity(auth, profile: profile))

            let wire = try await session(requiresProfile: true)
            let raw = try await SiloWireHTTP.exchange(
                method: "DELETE",
                path: try settingValuePath(key),
                query: scope.queryItems,
                session: wire
            )
            if raw.statusCode == 404 {
                throw SettingsAPIError.noValueAtScope
            }
            try throwSettingsStatusIfNeeded(raw, expected: 204)
            try await requireCurrentOwner(auth)
        } catch {
            throw SettingsAPIError.from(error, key: key.rawValue, scope: scope.scope)
        }
    }

    // MARK: - Requests (`/api/v2/requests*`)

    func requestsStatus() async throws -> RequestsFeatureStatus {
        try await requestsCall("GET", path: "/api/v2/requests/status", expected: 200)
    }

    func requestsSearch(
        query: String,
        mediaType: RequestMediaType = .all,
        page: Int = 1
    ) async throws -> RequestMediaPage {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw APIv2RequestsError.emptySearchQuery
        }
        let type: String
        switch mediaType {
        case .movie, .series, .all: type = mediaType.rawValue
        case .unknown: throw APIv2RequestsError.unsupportedMediaType
        }
        return try await requestsCall(
            "GET",
            path: "/api/v2/requests/search",
            query: ["q": query, "media_type": type, "page": String(max(page, 1))],
            expected: 200
        )
    }

    func requestsDiscover() async throws -> RequestDiscoverLayout {
        let collection: APIv2DiscoverSectionCollection = try await requestsCall(
            "GET", path: "/api/v2/requests/discover", expected: 200
        )
        return RequestDiscoverLayout(
            sections: collection.items,
            rowOrder: collection.rowOrder ?? []
        )
    }

    func requestsDiscoverRow(key: String, page: Int) async throws -> RequestDiscoverySection {
        let escaped = pathSegment(key)
        return try await requestsCall(
            "GET",
            path: "/api/v2/requests/discover/rows/\(escaped)",
            query: ["page": String(max(page, 1))],
            expected: 200
        )
    }

    func requestsDetail(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestMediaDetail {
        let type = try requestableMediaType(mediaType)
        return try await requestsCall(
            "GET", path: "/api/v2/requests/detail/\(type)/\(tmdbId)", expected: 200
        )
    }

    func createRequest(_ input: CreateRequestInput) async throws -> MediaRequest {
        _ = try requestableMediaType(input.mediaType)
        let body = try encodeRequestsBody(input)
        return try await requestsCall(
            "POST", path: "/api/v2/requests", body: body, expected: 201, mutation: true
        )
    }

    func myRequests() async throws -> [MediaRequest] {
        try await requestList(path: "/api/v2/requests/mine", maxPages: 100)
    }

    func cancelRequest(id: String, reason: String? = nil) async throws -> MediaRequest {
        let path = "/api/v2/requests/\(pathSegment(id))/cancel"
        let body = try encodeRequestsBody(CancelRequestBody(reason: reason))
        return try await requestsCall(
            "POST", path: path, body: body, expected: 200, mutation: true
        )
    }

    func removeFailedRequest(id: String) async throws {
        let path = "/api/v2/requests/\(pathSegment(id))"
        _ = try await requestsSend("DELETE", path: path, expected: 204, mutation: true)
    }

    func followRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestState {
        let type = try requestableMediaType(mediaType)
        return try await requestsCall(
            "PUT", path: "/api/v2/requests/follows/\(type)/\(tmdbId)", expected: 200
        )
    }

    func unfollowRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws {
        let type = try requestableMediaType(mediaType)
        _ = try await requestsSend(
            "DELETE", path: "/api/v2/requests/follows/\(type)/\(tmdbId)", expected: 204
        )
    }

    // MARK: - Internals

    private func session(
        requiresProfile: Bool,
        clearProfileID: Bool = false
    ) async throws -> SiloWireSession {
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
            profileToken: await tokens.getProfileToken(),
            clearProfileID: clearProfileID
        )
    }

    private func captureAuth() async throws -> CapturedOrdinaryRequestAuth {
        guard let auth = await tokens.captureOrdinaryRequestAuth() else {
            throw HTTPError.requestIdentityChanged
        }
        return auth
    }

    /// Shuffle writes refuse dispatch when there is no acting owner.
    private func mutationAuth() async throws -> CapturedOrdinaryRequestAuth {
        guard let auth = await tokens.captureOrdinaryRequestAuth() else {
            throw APIv2OwnerChangedBeforeDispatch()
        }
        return auth
    }

    private func requireCurrentOwner(_ auth: CapturedOrdinaryRequestAuth) async throws {
        guard await tokens.currentOrdinaryRequestAuth(matchingIdentityOf: auth) != nil else {
            throw HTTPError.requestIdentityChanged
        }
    }

    private func pathSegment(_ raw: String) -> String {
        CatalogPathSegment.encode(raw) ?? raw.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? raw
    }

    // MARK: Settings helpers

    private func writeProfile(explicit profileId: String?) async throws -> String {
        var resolved = profileId?.trimmingCharacters(in: .whitespacesAndNewlines)
        if resolved == nil || resolved?.isEmpty == true {
            resolved = await tokens.getProfileId()
        }
        guard let profile = resolved, !profile.isEmpty else {
            throw SettingsAPIError.profileRequired
        }
        return profile
    }

    private func profileIdentity(
        _ auth: CapturedOrdinaryRequestAuth,
        profile: String? = nil
    ) -> HTTPRequestIdentity? {
        guard let profile = profile ?? auth.profileId, !profile.isEmpty else { return nil }
        return HTTPRequestIdentity(
            serverId: auth.account.serverId,
            serverURL: auth.account.serverURL,
            profileId: profile,
            clientFamily: AppleDeviceIdentity.current.clientFamily
        )
    }

    private func requireSettingsIdentity(
        _ expected: HTTPRequestIdentity?,
        matches identity: HTTPRequestIdentity?
    ) throws {
        guard let expected else { return }
        let normalizedExpected = HTTPRequestIdentity(
            serverId: expected.serverId,
            serverURL: ServerRegistry.normalize(url: expected.serverURL),
            profileId: expected.profileId,
            clientFamily: expected.clientFamily
        )
        if normalizedExpected != identity { throw HTTPError.requestIdentityChanged }
    }

    private func throwSettingsStatusIfNeeded(
        _ raw: SiloWireHTTPRawResponse,
        expected: Int? = 200
    ) throws {
        if let expected, raw.statusCode == expected { return }
        if expected == nil, (200..<300).contains(raw.statusCode) { return }
        let body = String(data: raw.data, encoding: .utf8)
        if raw.statusCode == 404, APIv2Probe.isLegacyNotFound(body: body) {
            throw APIv2Error.serverUpdateRequired
        }
        throw SiloWireHTTP.mapStatusFailure(raw)
    }

    private func settingValuePath(_ key: SettingKey) throws -> String {
        guard let segment = CatalogPathSegment.encode(key.rawValue) else {
            throw SettingsAPIError.unknownSetting(key: key.rawValue)
        }
        return "/api/v2/settings/values/\(segment)"
    }

    private func settingReceipt(
        _ response: SiloWireHTTPRawResponse,
        key: SettingKey,
        scope: SettingScopeIdentity,
        profileID: String
    ) throws -> StoredSettingValue {
        guard response.statusCode == 200 else { throw APIv2Error.httpStatus(response.statusCode) }
        let receipt = try SiloWireHTTP.decodeSettingsWire(StoredSettingValue.self, data: response.data)
        let device = AppleDeviceIdentity.current
        var libraryID: String?
        var seriesID: String?
        switch scope {
        case .profileLibrary(let id): libraryID = String(id)
        case .profileSeries(let id): seriesID = id
        case .account, .profile, .profileClient, .profileDevice: break
        }
        guard receipt.key == key.rawValue,
              receipt.scope == scope.scope,
              receipt.revision > 0,
              receipt.profileId == (scope == .account ? nil : profileID),
              receipt.deviceId == (scope == .profileDevice ? device.id : nil),
              receipt.clientFamily == (scope == .profileClient ? device.clientFamily : nil),
              receipt.libraryId == libraryID,
              receipt.seriesId == seriesID else {
            throw APIv2Error.unexpectedSettingReceipt
        }
        return receipt
    }

    // MARK: Requests helpers

    private func requestsCall<T: Decodable>(
        _ method: String,
        path: String,
        query: [String: String] = [:],
        body: Data? = nil,
        expected: Int,
        mutation: Bool = false
    ) async throws -> T {
        let response = try await requestsSend(
            method, path: path, query: query, body: body, expected: expected, mutation: mutation
        )
        return try SiloWireHTTP.decodeArtwork(T.self, data: response.data, responseURL: response.url)
    }

    private func requestsSend(
        _ method: String,
        path: String,
        query: [String: String] = [:],
        body: Data? = nil,
        expected: Int,
        mutation: Bool = false
    ) async throws -> SiloWireHTTPRawResponse {
        let auth: CapturedOrdinaryRequestAuth
        do {
            auth = mutation ? try await mutationAuth() : try await captureAuth()
        } catch {
            if mutation, error is APIv2OwnerChangedBeforeDispatch {
                throw APIv2RequestsError.outcomeUnknownOwnerChanged
            }
            throw error
        }
        guard let profile = auth.profileId, !profile.isEmpty else {
            throw HTTPError.requestIdentityChanged
        }
        let wire = try await session(requiresProfile: true)
        let raw: SiloWireHTTPRawResponse
        do {
            raw = try await SiloWireHTTP.exchange(
                method: method, path: path, body: body, query: query, session: wire
            )
        } catch {
            if mutation { throw APIv2RequestsError.outcomeUnknownOwnerChanged }
            throw error
        }
        do {
            try await requireCurrentOwner(auth)
        } catch {
            if mutation { throw APIv2RequestsError.outcomeUnknownOwnerChanged }
            throw error
        }
        guard raw.statusCode == expected else { throw SiloWireHTTP.mapStatusFailure(raw) }
        return raw
    }

    private func requestList(path: String, maxPages: Int) async throws -> [MediaRequest] {
        let auth = try await captureAuth()
        guard let profile = auth.profileId, !profile.isEmpty else {
            throw HTTPError.requestIdentityChanged
        }
        var records: [MediaRequest] = []
        var cursor: String?
        var seen: Set<String> = []
        for _ in 0..<maxPages {
            var query = ["limit": "50"]
            if let cursor { query["cursor"] = cursor }
            let wire = try await session(requiresProfile: true)
            let raw = try await SiloWireHTTP.exchange(
                method: "GET", path: path, query: query, session: wire
            )
            guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
            try await requireCurrentOwner(auth)
            let response = try SiloWireHTTP.decodeArtwork(
                APIv2RequestsPage.self, data: raw.data, responseURL: raw.url
            )
            records.append(contentsOf: response.items)
            guard let page = response.page, page.hasMore else { return records }
            guard let next = page.nextCursor, !next.isEmpty, seen.insert(next).inserted else {
                throw APIv2Error.incompleteRequestList
            }
            cursor = next
        }
        throw APIv2Error.incompleteRequestList
    }

    private func requestableMediaType(_ type: RequestMediaType) throws -> String {
        switch type {
        case .movie, .series: return type.rawValue
        case .all, .unknown: throw APIv2RequestsError.unsupportedMediaType
        }
    }

    private func encodeRequestsBody<Body: Encodable>(_ body: Body) throws -> Data {
        try SiloWireHTTP.encodeSnakeCaseBody(body)
    }

    private func imageRequestQuery(
        _ surface: ArtworkSurface,
        slotWidthsOnly: Bool = false
    ) async -> [String: String] {
        await (imageSizes ?? .shared).requestQueryForImageRequest(surface, slotWidthsOnly: slotWidthsOnly)
    }

    private func serverHasBoxSets(_ auth: CapturedOrdinaryRequestAuth) async throws -> Bool {
        let serverId = auth.account.serverId
        if boxSetServerIds.contains(serverId) { return true }
        let supported = try await catalogSearchFeatures(auth: auth).boxSets
        try await requireCurrentOwner(auth)
        if supported { boxSetServerIds.insert(serverId) }
        return supported
    }

    private func catalogSearchFeatures(
        auth: CapturedOrdinaryRequestAuth
    ) async throws -> CatalogSearchFeatures {
        do {
            let wire = try await session(requiresProfile: true)
            let raw = try await SiloWireHTTP.exchange(
                method: "GET",
                path: "/api/v2/catalog/search/capabilities",
                session: wire
            )
            guard raw.statusCode == 200 else { throw SiloWireHTTP.mapStatusFailure(raw) }
            let caps = try SiloWireHTTP.decodeArtwork(
                APIv2CatalogSearchCapabilities.self, data: raw.data, responseURL: raw.url
            )
            return CatalogSearchFeatures(caps)
        } catch let error as APIv2Error {
            switch error {
            case .serverUpdateRequired, .httpStatus(404): return CatalogSearchFeatures()
            case .problem(let problem) where problem.status == 404: return CatalogSearchFeatures()
            default: throw error
            }
        } catch let error as SiloWireHTTPError {
            if case .badStatus(let code, _) = error, code == 404 {
                return CatalogSearchFeatures()
            }
            throw error
        }
    }

    static func themeAudioURL(_ raw: String, serverURL: String) -> URL? {
        if raw.hasPrefix("/") {
            var base = serverURL
            while base.hasSuffix("/") { base.removeLast() }
            return URL(string: base + raw)
        }
        guard let url = URL(string: raw), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http", url.host != nil else { return nil }
        return url
    }

    private func isCatalogRestart(_ error: Error) -> Bool {
        APIv2Error.isCatalogRestart(error)
    }

    private func isDeadCatalogCursor(_ error: Error) -> Bool {
        if isCatalogRestart(error) { return true }
        guard case SiloWireHTTPError.badStatus(let code, let body) = error else { return false }
        guard [400, 409, 422].contains(code) else { return false }
        return body.contains("invalid_cursor") || body.contains("invalid_catalog")
    }

    private func fetchCatalogPage(
        query: APIv2CatalogQuery,
        operation: APIv2CatalogOperation,
        cursor: String?,
        seen: Set<String>,
        auth: CapturedOrdinaryRequestAuth,
        startsOver: Bool = false
    ) async throws -> KyroCatalogListPage {
        guard let profile = auth.profileId, !profile.isEmpty else {
            throw HTTPError.requestIdentityChanged
        }
        try await requireCurrentOwner(auth)

        var parameters: [String: String]
        var body: Data?
        let method: String
        let path: String
        if operation == .query {
            let encoder = JSONEncoder()
            encoder.keyEncodingStrategy = .convertToSnakeCase
            body = try encoder.encode(APIv2CatalogQueryBody(query: query, cursor: cursor))
            parameters = query.artwork
            method = "POST"
            path = "/api/v2/catalog/query"
        } else {
            parameters = try query.getParameters()
            guard (parameters["groups"]?.utf8.count ?? 0) <= APIv2CatalogQuery.maxGetGroupsLength else {
                throw APIv2Error.invalidCatalogQuery
            }
            if let cursor { parameters["cursor"] = cursor }
            body = nil
            method = "GET"
            path = "/api/v2/catalog"
        }

        let wireSession = try await session(requiresProfile: true)
        let (data, responseURL) = try await SiloWireHTTP.fetchArtworkData(
            method: method,
            path: path,
            query: parameters,
            body: body,
            session: wireSession
        )
        try await requireCurrentOwner(auth)
        let page = try SiloWireHTTP.decodeArtwork(APIv2CatalogPage.self, data: data, responseURL: responseURL)

        var continuation: APIv2CatalogContinuation?
        if page.page.hasMore {
            guard let next = page.page.nextCursor, !next.isEmpty, !seen.contains(next) else {
                throw APIv2Error.invalidCatalogContinuation
            }
            let identity = HTTPRequestIdentity(
                serverId: auth.account.serverId,
                serverURL: auth.account.serverURL,
                profileId: profile,
                clientFamily: AppleDeviceIdentity.current.clientFamily
            )
            continuation = APIv2CatalogContinuation(
                query: query,
                operation: operation,
                cursor: next,
                seen: seen.union([next]),
                identity: identity,
                auth: auth
            )
        } else if let next = page.page.nextCursor, !next.isEmpty {
            throw APIv2Error.invalidCatalogContinuation
        }

        let result = APIv2CatalogResult(auth: auth, value: page, continuation: continuation)
        return SiloDomainMapping.catalogListPage(from: result, startsOver: startsOver)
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

private struct CreateShuffleWireBody: Encodable {
    let scope: ShuffleScopeRequest
}

private struct AdvanceShuffleWireBody: Encodable {
    let fromContentId: String
}

private struct SkipShuffleWireBody: Encodable {
    let nextContentId: String
}

private struct NavigationShortcutMutation: Encodable {
    let item: PrimaryMenuItem
    let present: Bool
}
