import Foundation

// Silo Adapter — production MediaServerClient for Silo Server.
// LICENSE: AGPL-3.0-or-later still applies to remaining Silo-derived Networking/
// (SiloAPI, APIv2*) used by transitional UI via MediaServerGate.silo.
// Catalog/session/settings/requests use SiloCatalogTransport (clean-room `/api/v2`).

/// Production ``MediaServerClient`` for Silo Server.
///
/// Catalog, settings, and requests go through ``SiloCatalogTransport`` (OpenAPI).
/// Call sites that still need Silo-specific surfaces may use ``MediaServerGate/silo``
/// while those capabilities remain on the legacy ``SiloAPI`` facade.
actor SiloMediaServerAdapter: MediaServerClient {
    static let shared = SiloMediaServerAdapter()

    let serverKind: MediaServerKind = .silo
    let capabilities: MediaServerCapabilities = .silo

    private let catalog: SiloCatalogTransport

    /// Legacy Silo facade for transitional UI (Live TV, Watch Party, AI, …).
    nonisolated var siloAPI: SiloAPI { .shared }

    init(catalog: SiloCatalogTransport = .shared) {
        self.catalog = catalog
    }

    func currentServerURL() async -> String {
        await catalog.currentServerURL()
    }

    func currentAccessToken() async -> String? {
        await catalog.currentAccessToken()
    }

    func currentProfileID() async -> String? {
        await catalog.currentProfileID()
    }

    func currentAuthSession() async throws -> KyroAuthSession {
        let account = try await catalog.accountMe()
        let url = await catalog.currentServerURL()
        let profile = await catalog.currentProfileID()
        let token = await catalog.currentAccessToken()
        return SiloDomainMapping.authSession(
            account: account,
            serverURL: url,
            profileID: profile,
            accessTokenPresent: token != nil
        )
    }

    func homeRows() async throws -> [KyroHomeRow] {
        // Artwork-sized OpenAPI home document, mapped at the adapter boundary.
        let document = try await catalog.homeSectionsDocument()
        return document.sections.map(SiloDomainMapping.homeRow(from:))
    }

    func libraries() async throws -> [KyroLibrary] {
        let rows = try await catalog.userLibraries()
        return rows.map(SiloDomainMapping.library(from:))
    }

    func librariesDocument() async throws -> LibrariesResponse {
        let rows = try await catalog.userLibraries()
        return try SiloDomainMapping.librariesResponse(from: rows)
    }

    func item(id: KyroItemID) async throws -> KyroMediaItem {
        let detail = try await catalog.catalogItem(id: id.rawValue)
        return SiloDomainMapping.item(from: detail)
    }

    func itemDetailDocument(contentId: String, libraryId: Int?) async throws -> KyroItemDetail {
        SiloDomainMapping.itemDetail(
            from: try await catalog.itemDetailDocument(contentId: contentId, libraryId: libraryId)
        )
    }

    func search(query: String, limit: Int) async throws -> [KyroMediaItem] {
        let items = try await catalog.search(query: query, limit: limit)
        return items.map(SiloDomainMapping.item(from:))
    }

    func searchPage(query: String, type: String?, limit: Int, cursor: String?) async throws -> KyroCatalogPage {
        let page = try await catalog.searchPage(query: query, type: type, limit: limit, cursor: cursor)
        let mapped = SiloDomainMapping.searchPage(from: page)
        return KyroCatalogPage(
            items: mapped.items,
            cursor: mapped.cursor,
            total: mapped.total,
            totalExact: mapped.totalExact
        )
    }

    func similarItems(id: KyroItemID, limit: Int) async throws -> [KyroMediaItem] {
        let items = try await catalog.similarItems(id: id.rawValue, limit: limit)
        return items.map(SiloDomainMapping.item(from:))
    }

    func favoriteItems() async throws -> [KyroMediaItem] {
        let items = try await catalog.favorites()
        return items.map(SiloDomainMapping.item(from:))
    }

    func watchlistItems() async throws -> [KyroMediaItem] {
        let items = try await catalog.watchlist()
        return items.map(SiloDomainMapping.item(from:))
    }

    func seasons(seriesID: KyroItemID) async throws -> [KyroSeasonSummary] {
        let rows = try await catalog.seasons(seriesID: seriesID.rawValue)
        return rows.map { SiloDomainMapping.season(from: $0, seriesID: seriesID) }
    }

    func seasonsDocument(seriesId: String, libraryId: Int?) async throws -> SeasonsResponse {
        try await catalog.seasonsDocument(seriesId: seriesId, libraryId: libraryId)
    }

    func episodes(seriesID: KyroItemID, seasonNumber: Int) async throws -> [KyroEpisode] {
        let rows = try await catalog.episodes(seriesID: seriesID.rawValue, seasonNumber: seasonNumber)
        return rows.map { SiloDomainMapping.episode(from: $0, seriesID: seriesID) }
    }

    func episodesDocument(seriesId: String, seasonNumber: Int, libraryId: Int?) async throws -> EpisodesResponse {
        try await catalog.episodesDocument(
            seriesId: seriesId,
            seasonNumber: seasonNumber,
            libraryId: libraryId
        )
    }

    func catalogPageDocument(_ query: APIv2CatalogQuery) async throws -> KyroCatalogListPage {
        SiloDomainMapping.catalogListPage(from: try await catalog.catalogPageDocument(query))
    }

    func nextCatalogPageDocument(_ continuation: APIv2CatalogContinuation) async throws -> KyroCatalogListPage {
        SiloDomainMapping.catalogListPage(from: try await catalog.nextCatalogPageDocument(continuation))
    }

    func libraryRows(libraryId: Int) async throws -> KyroLibrarySectionsPage {
        let read = try await catalog.librarySectionsDocument(libraryId: libraryId)
        return KyroLibrarySectionsPage(
            rows: read.response.sections.map(SiloDomainMapping.homeRow(from:)),
            auth: read.auth
        )
    }

    func libraryCollectionsDocument(libraryId: Int) async throws -> LibraryCollectionsResponse {
        try await catalog.libraryCollectionsDocument(libraryId: libraryId)
    }

    func personalCollectionsDocument() async throws -> CollectionsResponse {
        try await catalog.personalCollectionsDocument()
    }

    func collectionItemsDocument(collectionId: String) async throws -> CatalogResponse {
        try await catalog.collectionItemsDocument(collectionId: collectionId)
    }

    func collectionCapabilities() async throws -> APIv2CollectionCapabilities {
        try await catalog.collectionCapabilities()
    }

    func createCollection(name: String) async throws -> UserCollection {
        try await catalog.createCollection(name: name)
    }

    func createCollectionGroup(name: String) async throws -> CollectionGroup {
        try await catalog.createCollectionGroup(name: name)
    }

    func collectionEditor(id: String) async throws -> CollectionEditor<UserCollection> {
        try await catalog.collectionEditor(id: id)
    }

    func collectionGroupEditor(id: String) async throws -> CollectionEditor<CollectionGroup> {
        try await catalog.collectionGroupEditor(id: id)
    }

    func moveCollection(_ version: CollectionEditVersion, toGroupId groupId: String?) async throws -> UserCollection {
        try await catalog.moveCollection(version, toGroupId: groupId)
    }

    func renameCollectionGroup(_ version: CollectionEditVersion, name: String) async throws -> CollectionGroup {
        try await catalog.renameCollectionGroup(version, name: name)
    }

    func deleteCollection(_ version: CollectionEditVersion) async throws {
        try await catalog.deleteCollection(version)
    }

    func deleteCollectionGroup(_ version: CollectionEditVersion) async throws {
        try await catalog.deleteCollectionGroup(version)
    }

    func householdProfileList() async throws -> HouseholdProfileList {
        try await catalog.householdProfileList()
    }

    func listProfiles() async throws -> [UserProfile] {
        try await catalog.listProfiles()
    }

    func verifyProfileSelection(profileId: String, pin: String?) async throws -> String? {
        try await catalog.verifyProfileSelection(profileId: profileId, pin: pin)
    }

    func createProfile(
        name: String,
        avatarEmoji: String?,
        pin: String?,
        isChild: Bool,
        maxContentRating: String?,
        libraryRestrictionsEnabled: Bool,
        allowedLibraryIds: [Int],
        requestsAllowed: Bool?
    ) async throws -> UserProfile {
        try await catalog.createProfile(
            name: name,
            avatarEmoji: avatarEmoji,
            pin: pin,
            isChild: isChild,
            maxContentRating: maxContentRating,
            libraryRestrictionsEnabled: libraryRestrictionsEnabled,
            allowedLibraryIds: allowedLibraryIds,
            requestsAllowed: requestsAllowed
        )
    }

    func updateProfile(profileId: String, body: UpdateProfileBody) async throws {
        try await catalog.updateProfile(profileId: profileId, body: body)
    }

    func person(id: String) async throws -> Person {
        try await catalog.person(id: id)
    }

    func refreshPerson(id: String) async throws {
        try await catalog.refreshPerson(id: id)
    }

    func boxSet(id: String, libraryId: Int) async throws -> CatalogBoxSetDetail {
        try await catalog.boxSet(id: id, libraryId: libraryId)
    }

    func itemBoxSet(contentId: String, libraryId: Int?) async throws -> CatalogBoxSetDetail? {
        try await catalog.itemBoxSet(contentId: contentId, libraryId: libraryId)
    }

    func searchBoxSets(query: String, limit: Int) async throws -> [CatalogBoxSet] {
        try await catalog.searchBoxSets(query: query, limit: limit)
    }

    func requestTrailersRefresh(contentId: String) async throws -> TrailerRefreshResponse {
        try await catalog.requestTrailersRefresh(contentId: contentId)
    }

    func themeSongsCapability() async throws -> APIv2ThemeSongsCapability {
        try await catalog.themeSongsCapability()
    }

    func themePlayback(ownerId: String, themeId: String) async throws -> ThemeMusicGrant {
        try await catalog.themePlayback(ownerId: ownerId, themeId: themeId)
    }

    func recommendationsDiscoverRows() async throws -> [KyroHomeRow] {
        // Discover shelves stay wire-shaped inside the adapter; UI gets Kyro rows.
        let response = try await catalog.recommendationsDiscover()
        return response.sections.map(SiloDomainMapping.homeRow(from:))
    }

    func calendarEvents(
        start: String,
        end: String,
        filter: String,
        timezone: String
    ) async throws -> CalendarResponse {
        try await catalog.calendarEvents(
            start: start, end: end, filter: filter, timezone: timezone
        )
    }

    func catalogLetters(_ query: APIv2CatalogQuery) async throws -> APIv2CatalogLetters? {
        try await catalog.catalogLetters(query)
    }

    func catalogFilters(libraryId: Int?, includeTechnical: Bool) async throws -> APIv2CatalogFilters {
        try await catalog.catalogFilters(libraryId: libraryId, includeTechnical: includeTechnical)
    }

    func searchPeople(query: String, mediaScope: String?, limit: Int) async throws -> [Person] {
        try await catalog.searchPeople(query: query, mediaScope: mediaScope, limit: limit)
    }

    func catalogSearchFeatures() async throws -> CatalogSearchFeatures {
        try await catalog.catalogSearchFeatures()
    }

    func shownRatingSources() async throws -> Set<String> {
        try await catalog.shownRatingSources()
    }

    func homeSectionItemLimitMax() async throws -> (serverID: String, max: Int?) {
        try await catalog.homeSectionItemLimitMax()
    }

    func imageSizeCapability() async throws -> ImageSizeCapabilityResponse {
        try await catalog.imageSizeCapability()
    }

    func currentUser() async throws -> UserInfo {
        try await catalog.currentUser()
    }

    func shuffleCapability() async throws -> APIv2ShuffleCapability {
        try await catalog.shuffleCapability()
    }

    func createShuffle(scope: ShuffleScopeRequest) async throws -> APIv2Shuffle {
        try await catalog.createShuffle(scope: scope)
    }

    func shuffle(id: String) async throws -> APIv2Shuffle {
        try await catalog.shuffle(id: id)
    }

    func advanceShuffle(id: String, fromContentId: String) async throws -> APIv2Shuffle {
        try await catalog.advanceShuffle(id: id, fromContentId: fromContentId)
    }

    func skipShuffleItem(id: String, nextContentId: String) async throws -> APIv2Shuffle {
        try await catalog.skipShuffleItem(id: id, nextContentId: nextContentId)
    }

    func deleteShuffle(id: String) async throws {
        try await catalog.deleteShuffle(id: id)
    }

    func preparePlayback(_ request: KyroPlaybackRequest) async throws -> KyroPlaybackSession {
        let detail = try await catalog.watchDetail(id: request.itemID.rawValue)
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
        let detail = try await catalog.watchDetail(id: id.rawValue)
        return SiloDomainMapping.watchDetail(from: detail)
    }

    func watchDetailDocument(contentId: String, libraryId: Int?) async throws -> WatchDetail {
        try await catalog.watchDetailDocument(contentId: contentId, libraryId: libraryId)
    }

    func watchTrickplay(contentId: String, fileId: Int) async throws -> ServerTrickplay {
        try await catalog.watchTrickplay(contentId: contentId, fileId: fileId)
    }

    func getContractCapabilities(
        requestIdentity: HTTPRequestIdentity?
    ) async -> SettingsCapabilitiesResult {
        await catalog.getContractCapabilities(requestIdentity: requestIdentity)
    }

    func overlayConfig(requestIdentity: HTTPRequestIdentity?) async throws -> APIv2OverlayConfig {
        try await catalog.overlayConfig(requestIdentity: requestIdentity)
    }

    func getEffectiveValues(
        keys: [SettingKey],
        libraryIds: [Int],
        seriesIds: [String],
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> EffectiveSettingValuesResponse {
        try await catalog.getEffectiveValues(
            keys: keys,
            libraryIds: libraryIds,
            seriesIds: seriesIds,
            requestIdentity: requestIdentity
        )
    }

    func putValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        value: SettingJSONValue,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> StoredSettingValue {
        try await catalog.putValue(
            key: key,
            scope: scope,
            value: value,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }

    func putNavigationShortcutItem(
        _ item: PrimaryMenuItem,
        present: Bool,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> StoredSettingValue {
        try await catalog.putNavigationShortcutItem(
            item,
            present: present,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }

    func deleteValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws {
        try await catalog.deleteValue(
            key: key,
            scope: scope,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }

    func requestsStatus() async throws -> RequestsFeatureStatus {
        try await catalog.requestsStatus()
    }

    func requestsSearch(query: String, mediaType: RequestMediaType, page: Int) async throws -> RequestMediaPage {
        try await catalog.requestsSearch(query: query, mediaType: mediaType, page: page)
    }

    func requestsDiscover() async throws -> RequestDiscoverLayout {
        try await catalog.requestsDiscover()
    }

    func requestsDiscoverRow(key: String, page: Int) async throws -> RequestDiscoverySection {
        try await catalog.requestsDiscoverRow(key: key, page: page)
    }

    func requestsDetail(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestMediaDetail {
        try await catalog.requestsDetail(mediaType: mediaType, tmdbId: tmdbId)
    }

    func createRequest(_ input: CreateRequestInput) async throws -> MediaRequest {
        try await catalog.createRequest(input)
    }

    func myRequests() async throws -> [MediaRequest] {
        try await catalog.myRequests()
    }

    func cancelRequest(id: String, reason: String?) async throws -> MediaRequest {
        try await catalog.cancelRequest(id: id, reason: reason)
    }

    func removeFailedRequest(id: String) async throws {
        try await catalog.removeFailedRequest(id: id)
    }

    func followRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestState {
        try await catalog.followRequestMedia(mediaType: mediaType, tmdbId: tmdbId)
    }

    func unfollowRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws {
        try await catalog.unfollowRequestMedia(mediaType: mediaType, tmdbId: tmdbId)
    }

    func dismissContinueWatching(itemID: KyroItemID, progressUpdatedAt: String) async throws {
        try await catalog.dismissContinueWatching(
            itemID: itemID.rawValue,
            progressUpdatedAt: progressUpdatedAt
        )
    }

    func dismissNextUp(itemID: KyroItemID, seriesID: KyroItemID) async throws {
        try await catalog.dismissNextUp(itemID: itemID.rawValue, seriesID: seriesID.rawValue)
    }
}
