import Foundation

/// Small facade so high-traffic UI can depend on Kyro domain types without
/// importing Silo adapter details at every call site.
enum MediaServerGate {
    /// Transitional Silo wire facade for screens that still need APIv2 DTOs,
    /// Live TV, downloads, auth/playback, or peer-control. Prefer typed
    /// methods below (settings/requests are on the gate).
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

    /// Transitional item detail (`ItemDetail`) via clean-room transport.
    @MainActor
    static func itemDetail(contentId: String, libraryId: Int? = nil) async throws -> ItemDetail {
        try await client.itemDetailDocument(contentId: contentId, libraryId: libraryId)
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

    /// Transitional seasons document (`SeasonsResponse`) via clean-room transport.
    @MainActor
    static func seasons(seriesId: String, libraryId: Int? = nil) async throws -> SeasonsResponse {
        try await client.seasonsDocument(seriesId: seriesId, libraryId: libraryId)
    }

    @MainActor
    static func episodes(seriesID: String, seasonNumber: Int) async throws -> [KyroEpisode] {
        try await client.episodes(
            seriesID: KyroItemID(rawValue: seriesID),
            seasonNumber: seasonNumber
        )
    }

    /// Transitional episodes document (`EpisodesResponse`) via clean-room transport.
    @MainActor
    static func episodes(
        seriesId: String,
        seasonNumber: Int,
        libraryId: Int? = nil
    ) async throws -> EpisodesResponse {
        try await client.episodesDocument(
            seriesId: seriesId,
            seasonNumber: seasonNumber,
            libraryId: libraryId
        )
    }

    /// Catalog list page mapped to Kyro items at the gate (browse / history / …).
    @MainActor
    static func catalogPage(_ query: APIv2CatalogQuery) async throws -> KyroCatalogListPage {
        SiloDomainMapping.catalogListPage(from: try await client.catalogPageDocument(query))
    }

    /// Next catalog list page mapped to Kyro items at the gate.
    @MainActor
    static func nextCatalogPage(_ continuation: APIv2CatalogContinuation) async throws -> KyroCatalogListPage {
        SiloDomainMapping.catalogListPage(from: try await client.nextCatalogPageDocument(continuation))
    }

    @MainActor
    static func librarySections(libraryId: Int) async throws -> APIv2LibrarySectionsRead {
        try await client.librarySectionsDocument(libraryId: libraryId)
    }

    /// Transitional library Collections tab via clean-room transport.
    @MainActor
    static func libraryCollections(libraryId: Int) async throws -> LibraryCollectionsResponse {
        try await client.libraryCollectionsDocument(libraryId: libraryId)
    }

    /// Transitional personal collections list via clean-room transport.
    @MainActor
    static func personalCollections() async throws -> CollectionsResponse {
        try await client.personalCollectionsDocument()
    }

    /// Transitional personal collection cards via clean-room transport.
    @MainActor
    static func collectionItems(collectionId: String) async throws -> CatalogResponse {
        try await client.collectionItemsDocument(collectionId: collectionId)
    }

    /// Personal collection capabilities via clean-room transport.
    @MainActor
    static func collectionCapabilities() async throws -> APIv2CollectionCapabilities {
        try await client.collectionCapabilities()
    }

    @MainActor
    static func createCollection(name: String) async throws -> UserCollection {
        try await client.createCollection(name: name)
    }

    @MainActor
    static func createCollectionGroup(name: String) async throws -> CollectionGroup {
        try await client.createCollectionGroup(name: name)
    }

    @MainActor
    static func collectionEditor(id: String) async throws -> CollectionEditor<UserCollection> {
        try await client.collectionEditor(id: id)
    }

    @MainActor
    static func collectionGroupEditor(id: String) async throws -> CollectionEditor<CollectionGroup> {
        try await client.collectionGroupEditor(id: id)
    }

    @MainActor
    static func moveCollection(
        _ version: CollectionEditVersion,
        toGroupId groupId: String?
    ) async throws -> UserCollection {
        try await client.moveCollection(version, toGroupId: groupId)
    }

    @MainActor
    static func renameCollectionGroup(
        _ version: CollectionEditVersion,
        name: String
    ) async throws -> CollectionGroup {
        try await client.renameCollectionGroup(version, name: name)
    }

    @MainActor
    static func deleteCollection(_ version: CollectionEditVersion) async throws {
        try await client.deleteCollection(version)
    }

    @MainActor
    static func deleteCollectionGroup(_ version: CollectionEditVersion) async throws {
        try await client.deleteCollectionGroup(version)
    }

    // MARK: Household profiles / person

    @MainActor
    static func householdProfileList() async throws -> HouseholdProfileList {
        try await client.householdProfileList()
    }

    @MainActor
    static func listProfiles() async throws -> [UserProfile] {
        try await client.listProfiles()
    }

    @MainActor
    static func verifyProfileSelection(profileId: String, pin: String?) async throws -> String? {
        try await client.verifyProfileSelection(profileId: profileId, pin: pin)
    }

    @MainActor
    static func createProfile(
        name: String,
        avatarEmoji: String?,
        pin: String?,
        isChild: Bool,
        maxContentRating: String? = nil,
        libraryRestrictionsEnabled: Bool = false,
        allowedLibraryIds: [Int] = [],
        requestsAllowed: Bool? = nil
    ) async throws -> UserProfile {
        try await client.createProfile(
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

    @MainActor
    static func updateProfile(profileId: String, body: UpdateProfileBody) async throws {
        try await client.updateProfile(profileId: profileId, body: body)
    }

    @MainActor
    static func person(id: String) async throws -> Person {
        try await client.person(id: id)
    }

    @MainActor
    static func refreshPerson(id: String) async throws {
        try await client.refreshPerson(id: id)
    }

    // MARK: Box sets / trailers / theme / discover / calendar

    @MainActor
    static func boxSet(id: String, libraryId: Int) async throws -> CatalogBoxSetDetail {
        try await client.boxSet(id: id, libraryId: libraryId)
    }

    @MainActor
    static func itemBoxSet(contentId: String, libraryId: Int?) async throws -> CatalogBoxSetDetail? {
        try await client.itemBoxSet(contentId: contentId, libraryId: libraryId)
    }

    @MainActor
    static func searchBoxSets(query: String, limit: Int) async throws -> [CatalogBoxSet] {
        try await client.searchBoxSets(query: query, limit: limit)
    }

    @MainActor
    static func requestTrailersRefresh(contentId: String) async throws -> TrailerRefreshResponse {
        try await client.requestTrailersRefresh(contentId: contentId)
    }

    @MainActor
    static func themeSongsCapability() async throws -> APIv2ThemeSongsCapability {
        try await client.themeSongsCapability()
    }

    @MainActor
    static func themePlayback(ownerId: String, themeId: String) async throws -> ThemeMusicGrant {
        try await client.themePlayback(ownerId: ownerId, themeId: themeId)
    }

    @MainActor
    static func recommendationsDiscover() async throws -> SectionsResponse {
        try await client.recommendationsDiscover()
    }

    @MainActor
    static func recommendationsDiscoverRows() async throws -> [KyroHomeRow] {
        try await client.recommendationsDiscoverRows()
    }

    @MainActor
    static func calendarEvents(
        start: String,
        end: String,
        filter: String,
        timezone: String
    ) async throws -> CalendarResponse {
        try await client.calendarEvents(
            start: start, end: end, filter: filter, timezone: timezone
        )
    }

    // MARK: Catalog letters / filters / people / search / ratings

    @MainActor
    static func catalogLetters(_ query: APIv2CatalogQuery) async throws -> APIv2CatalogLetters? {
        try await client.catalogLetters(query)
    }

    @MainActor
    static func catalogFilters(
        libraryId: Int?,
        includeTechnical: Bool = true
    ) async throws -> APIv2CatalogFilters {
        try await client.catalogFilters(libraryId: libraryId, includeTechnical: includeTechnical)
    }

    @MainActor
    static func searchPeople(
        query: String,
        mediaScope: String?,
        limit: Int
    ) async throws -> [Person] {
        try await client.searchPeople(query: query, mediaScope: mediaScope, limit: limit)
    }

    @MainActor
    static func catalogSearchFeatures() async throws -> CatalogSearchFeatures {
        try await client.catalogSearchFeatures()
    }

    @MainActor
    static func shownRatingSources() async throws -> Set<String> {
        try await client.shownRatingSources()
    }

    @MainActor
    static func homeSectionItemLimitMax() async throws -> (serverID: String, max: Int?) {
        try await client.homeSectionItemLimitMax()
    }

    @MainActor
    static func imageSizeCapability() async throws -> ImageSizeCapabilityResponse {
        try await client.imageSizeCapability()
    }

    @MainActor
    static func currentUser() async throws -> UserInfo {
        try await client.currentUser()
    }

    /// Artwork size query entries for image-bearing reads.
    static func artworkQuery(
        _ surface: ArtworkSurface,
        slotWidthsOnly: Bool = false
    ) async -> [String: String] {
        await ImageSizeCapability.shared.requestQueryForImageRequest(
            surface, slotWidthsOnly: slotWidthsOnly
        )
    }

    /// True while `auth` still names the active server, account and profile.
    static func isCurrentOwner(_ auth: CapturedOrdinaryRequestAuth) async -> Bool {
        await TokenStore.shared.currentOrdinaryRequestAuth(matchingIdentityOf: auth) != nil
    }

    // MARK: Shuffle

    @MainActor
    static func shuffleCapability() async throws -> APIv2ShuffleCapability {
        try await client.shuffleCapability()
    }

    @MainActor
    static func createShuffle(scope: ShuffleScopeRequest) async throws -> APIv2Shuffle {
        try await client.createShuffle(scope: scope)
    }

    @MainActor
    static func shuffle(id: String) async throws -> APIv2Shuffle {
        try await client.shuffle(id: id)
    }

    @MainActor
    static func advanceShuffle(id: String, fromContentId: String) async throws -> APIv2Shuffle {
        try await client.advanceShuffle(id: id, fromContentId: fromContentId)
    }

    @MainActor
    static func skipShuffleItem(id: String, nextContentId: String) async throws -> APIv2Shuffle {
        try await client.skipShuffleItem(id: id, nextContentId: nextContentId)
    }

    @MainActor
    static func deleteShuffle(id: String) async throws {
        try await client.deleteShuffle(id: id)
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

    /// Transitional watch document (`WatchDetail`) via clean-room transport.
    @MainActor
    static func watchDetail(contentId: String, libraryId: Int? = nil) async throws -> WatchDetail {
        try await client.watchDetailDocument(contentId: contentId, libraryId: libraryId)
    }

    @MainActor
    static func watchTrickplay(contentId: String, fileId: Int) async throws -> ServerTrickplay {
        try await client.watchTrickplay(contentId: contentId, fileId: fileId)
    }

    // MARK: Settings

    @MainActor
    static func getContractCapabilities(
        requestIdentity: HTTPRequestIdentity? = nil
    ) async -> SettingsCapabilitiesResult {
        await client.getContractCapabilities(requestIdentity: requestIdentity)
    }

    @MainActor
    static func overlayConfig(requestIdentity: HTTPRequestIdentity? = nil) async throws -> APIv2OverlayConfig {
        try await client.overlayConfig(requestIdentity: requestIdentity)
    }

    @MainActor
    static func getEffectiveValues(
        keys: [SettingKey] = [],
        libraryIds: [Int] = [],
        seriesIds: [String] = [],
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> EffectiveSettingValuesResponse {
        try await client.getEffectiveValues(
            keys: keys,
            libraryIds: libraryIds,
            seriesIds: seriesIds,
            requestIdentity: requestIdentity
        )
    }

    @MainActor
    @discardableResult
    static func putValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        value: SettingJSONValue,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> StoredSettingValue {
        try await client.putValue(
            key: key,
            scope: scope,
            value: value,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }

    @MainActor
    @discardableResult
    static func putNavigationShortcutItem(
        _ item: PrimaryMenuItem,
        present: Bool,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> StoredSettingValue {
        try await client.putNavigationShortcutItem(
            item,
            present: present,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }

    @MainActor
    static func deleteValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws {
        try await client.deleteValue(
            key: key,
            scope: scope,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }

    // MARK: Requests

    @MainActor
    static func requestsStatus() async throws -> RequestsFeatureStatus {
        try await client.requestsStatus()
    }

    @MainActor
    static func requestsSearch(
        query: String,
        mediaType: RequestMediaType = .all,
        page: Int = 1
    ) async throws -> RequestMediaPage {
        try await reprobingWhenRequestsAreOff {
            try await client.requestsSearch(query: query, mediaType: mediaType, page: page)
        }
    }

    @MainActor
    static func requestsDiscover() async throws -> RequestDiscoverLayout {
        try await reprobingWhenRequestsAreOff {
            try await client.requestsDiscover()
        }
    }

    @MainActor
    static func requestsDiscoverRow(key: String, page: Int) async throws -> RequestDiscoverySection {
        try await reprobingWhenRequestsAreOff {
            try await client.requestsDiscoverRow(key: key, page: page)
        }
    }

    @MainActor
    static func requestsDetail(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestMediaDetail {
        try await reprobingWhenRequestsAreOff {
            try await client.requestsDetail(mediaType: mediaType, tmdbId: tmdbId)
        }
    }

    @MainActor
    static func createRequest(_ input: CreateRequestInput) async throws -> MediaRequest {
        try await reprobingWhenRequestsAreOff {
            try await client.createRequest(input)
        }
    }

    @MainActor
    static func myRequests() async throws -> [MediaRequest] {
        try await reprobingWhenRequestsAreOff {
            try await client.myRequests()
        }
    }

    @MainActor
    static func cancelRequest(id: String, reason: String? = nil) async throws -> MediaRequest {
        try await reprobingWhenRequestsAreOff {
            try await client.cancelRequest(id: id, reason: reason)
        }
    }

    @MainActor
    static func removeFailedRequest(id: String) async throws {
        try await reprobingWhenRequestsAreOff {
            try await client.removeFailedRequest(id: id)
        }
    }

    @MainActor
    static func followRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestState {
        try await reprobingWhenRequestsAreOff {
            try await client.followRequestMedia(mediaType: mediaType, tmdbId: tmdbId)
        }
    }

    @MainActor
    static func unfollowRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws {
        try await reprobingWhenRequestsAreOff {
            try await client.unfollowRequestMedia(mediaType: mediaType, tmdbId: tmdbId)
        }
    }

    /// A requests call refused because the capability is off or the account
    /// is blocked means the cached flag may be stale: re-probe so entry
    /// points hide and an open Requests screen closes.
    @MainActor
    private static func reprobingWhenRequestsAreOff<T>(_ call: () async throws -> T) async throws -> T {
        do {
            return try await call()
        } catch {
            if RequestsFeatureStore.shouldReprobe(after: error) {
                Task { @MainActor in await RequestsFeatureStore.shared.refresh() }
            }
            throw error
        }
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
