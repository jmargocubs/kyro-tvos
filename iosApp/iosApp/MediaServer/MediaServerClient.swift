import Foundation

/// App-owned boundary between Kyro X and a media-server backend.
///
/// Kyro X is a client product. UI and Kyro feature code should depend on this
/// protocol (and on ``KyroMediaItem`` / related domain types) rather than on
/// Silo-named types directly. Today's production backend is Silo Server,
/// spoken through ``SiloMediaServerAdapter`` → ``SiloAPI`` / ``APIv2Client``.
///
/// ## Migration note
///
/// Prefer ``MediaServerGate`` / ``MediaServerSession`` at UI call sites.
/// ``MediaServerGate/silo`` is the transitional Silo wire facade while screens
/// still need APIv2 DTOs. Broad clean-room rewrite of wire types is later.
///
/// ## What does *not* belong here
///
/// - Silo wire DTO names (`APIv2*`) — Silo HTTP contract.
/// - Bonjour service types (`_silo._tcp`, …) — Silo LAN discovery.
/// - Peer-control framing (`SiloControl*`, `SiloFrame`) — Silo LAN protocol.
protocol MediaServerClient: Actor {
    var serverKind: MediaServerKind { get }
    var capabilities: MediaServerCapabilities { get }

    // MARK: Session / auth

    func currentServerURL() async -> String
    func currentAccessToken() async -> String?
    func currentProfileID() async -> String?
    func currentAuthSession() async throws -> KyroAuthSession

    // MARK: Library / browse / search

    func homeRows() async throws -> [KyroHomeRow]
    /// Transitional Home document for screens still on `SectionsResponse`.
    func homeSectionsDocument() async throws -> SectionsResponse
    func libraries() async throws -> [KyroLibrary]
    /// Transitional library list for screens still on `LibrariesResponse`.
    func librariesDocument() async throws -> LibrariesResponse
    func item(id: KyroItemID) async throws -> KyroMediaItem
    /// Transitional detail document for screens still on `ItemDetail`.
    func itemDetailDocument(contentId: String, libraryId: Int?) async throws -> ItemDetail
    func search(query: String, limit: Int) async throws -> [KyroMediaItem]
    func searchPage(query: String, type: String?, limit: Int, cursor: String?) async throws -> KyroCatalogPage
    func similarItems(id: KyroItemID, limit: Int) async throws -> [KyroMediaItem]
    func favoriteItems() async throws -> [KyroMediaItem]
    func watchlistItems() async throws -> [KyroMediaItem]
    func seasons(seriesID: KyroItemID) async throws -> [KyroSeasonSummary]
    /// Transitional seasons document for screens still on `SeasonsResponse`.
    func seasonsDocument(seriesId: String, libraryId: Int?) async throws -> SeasonsResponse
    func episodes(seriesID: KyroItemID, seasonNumber: Int) async throws -> [KyroEpisode]
    /// Transitional episodes document for screens still on `EpisodesResponse`.
    func episodesDocument(seriesId: String, seasonNumber: Int, libraryId: Int?) async throws -> EpisodesResponse
    /// First / next catalog list page (browse, history, person, collection, …).
    func catalogPageDocument(_ query: APIv2CatalogQuery) async throws -> CatalogListPage
    func nextCatalogPageDocument(_ continuation: APIv2CatalogContinuation) async throws -> CatalogListPage
    /// Library shelf document (`APIv2LibrarySectionsRead`).
    func librarySectionsDocument(libraryId: Int) async throws -> APIv2LibrarySectionsRead
    /// Library Collections tab document.
    func libraryCollectionsDocument(libraryId: Int) async throws -> LibraryCollectionsResponse
    /// Personal collections list document.
    func personalCollectionsDocument() async throws -> CollectionsResponse
    /// All cards in a personal collection (paged catalog reads).
    func collectionItemsDocument(collectionId: String) async throws -> CatalogResponse
    /// Personal collection store capabilities (`GET /api/v2/collections/capabilities`).
    func collectionCapabilities() async throws -> APIv2CollectionCapabilities
    func createCollection(name: String) async throws -> UserCollection
    func createCollectionGroup(name: String) async throws -> CollectionGroup
    func collectionEditor(id: String) async throws -> CollectionEditor<UserCollection>
    func collectionGroupEditor(id: String) async throws -> CollectionEditor<CollectionGroup>
    func moveCollection(_ version: CollectionEditVersion, toGroupId groupId: String?) async throws -> UserCollection
    func renameCollectionGroup(_ version: CollectionEditVersion, name: String) async throws -> CollectionGroup
    func deleteCollection(_ version: CollectionEditVersion) async throws
    func deleteCollectionGroup(_ version: CollectionEditVersion) async throws

    // MARK: Household profiles / person

    func householdProfileList() async throws -> HouseholdProfileList
    func listProfiles() async throws -> [UserProfile]
    func verifyProfileSelection(profileId: String, pin: String?) async throws -> String?
    func createProfile(
        name: String,
        avatarEmoji: String?,
        pin: String?,
        isChild: Bool,
        maxContentRating: String?,
        libraryRestrictionsEnabled: Bool,
        allowedLibraryIds: [Int],
        requestsAllowed: Bool?
    ) async throws -> UserProfile
    func updateProfile(profileId: String, body: UpdateProfileBody) async throws
    func person(id: String) async throws -> Person
    func refreshPerson(id: String) async throws

    // MARK: Box sets / trailers / theme / discover / calendar

    func boxSet(id: String, libraryId: Int) async throws -> CatalogBoxSetDetail
    func itemBoxSet(contentId: String, libraryId: Int?) async throws -> CatalogBoxSetDetail?
    func searchBoxSets(query: String, limit: Int) async throws -> [CatalogBoxSet]
    func requestTrailersRefresh(contentId: String) async throws -> TrailerRefreshResponse
    func themeSongsCapability() async throws -> APIv2ThemeSongsCapability
    func themePlayback(ownerId: String, themeId: String) async throws -> ThemeMusicGrant
    func recommendationsDiscover() async throws -> SectionsResponse
    /// Clean-room For You rows; maps the transitional discover document.
    func recommendationsDiscoverRows() async throws -> [KyroHomeRow]
    func calendarEvents(
        start: String,
        end: String,
        filter: String,
        timezone: String
    ) async throws -> CalendarResponse

    // MARK: Catalog letters / filters / people / search / ratings

    func catalogLetters(_ query: APIv2CatalogQuery) async throws -> APIv2CatalogLetters?
    func catalogFilters(libraryId: Int?, includeTechnical: Bool) async throws -> APIv2CatalogFilters
    func searchPeople(query: String, mediaScope: String?, limit: Int) async throws -> [Person]
    func catalogSearchFeatures() async throws -> CatalogSearchFeatures
    func shownRatingSources() async throws -> Set<String>
    func homeSectionItemLimitMax() async throws -> (serverID: String, max: Int?)
    func imageSizeCapability() async throws -> ImageSizeCapabilityResponse
    func currentUser() async throws -> UserInfo

    // MARK: Shuffle

    func shuffleCapability() async throws -> APIv2ShuffleCapability
    func createShuffle(scope: ShuffleScopeRequest) async throws -> APIv2Shuffle
    func shuffle(id: String) async throws -> APIv2Shuffle
    func advanceShuffle(id: String, fromContentId: String) async throws -> APIv2Shuffle
    func skipShuffleItem(id: String, nextContentId: String) async throws -> APIv2Shuffle
    func deleteShuffle(id: String) async throws

    // MARK: Playback

    func preparePlayback(_ request: KyroPlaybackRequest) async throws -> KyroPlaybackSession
    func watchDetail(id: KyroItemID) async throws -> KyroWatchDetail
    /// Transitional watch document for screens still on `WatchDetail`.
    func watchDetailDocument(contentId: String, libraryId: Int?) async throws -> WatchDetail
    func watchTrickplay(contentId: String, fileId: Int) async throws -> ServerTrickplay

    // MARK: Settings

    func getContractCapabilities(
        requestIdentity: HTTPRequestIdentity?
    ) async -> SettingsCapabilitiesResult
    func overlayConfig(requestIdentity: HTTPRequestIdentity?) async throws -> APIv2OverlayConfig
    func getEffectiveValues(
        keys: [SettingKey],
        libraryIds: [Int],
        seriesIds: [String],
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> EffectiveSettingValuesResponse
    func putValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        value: SettingJSONValue,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> StoredSettingValue
    func putNavigationShortcutItem(
        _ item: PrimaryMenuItem,
        present: Bool,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> StoredSettingValue
    func deleteValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws

    // MARK: Requests

    func requestsStatus() async throws -> RequestsFeatureStatus
    func requestsSearch(query: String, mediaType: RequestMediaType, page: Int) async throws -> RequestMediaPage
    func requestsDiscover() async throws -> RequestDiscoverLayout
    func requestsDiscoverRow(key: String, page: Int) async throws -> RequestDiscoverySection
    func requestsDetail(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestMediaDetail
    func createRequest(_ input: CreateRequestInput) async throws -> MediaRequest
    func myRequests() async throws -> [MediaRequest]
    func cancelRequest(id: String, reason: String?) async throws -> MediaRequest
    func removeFailedRequest(id: String) async throws
    func followRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestState
    func unfollowRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws

    // MARK: Progress / personal state

    func dismissContinueWatching(itemID: KyroItemID, progressUpdatedAt: String) async throws
    func dismissNextUp(itemID: KyroItemID, seriesID: KyroItemID) async throws
}

/// Process-wide active backend. UI that is not yet injected should go through
/// this rather than growing new direct `SiloAPI.shared` call sites.
@MainActor
enum MediaServerSession {
    /// The live adapter for the active saved server.
    private(set) static var client: any MediaServerClient = SiloMediaServerAdapter.shared

    /// Capabilities of the active client (Silo today).
    static var capabilities: MediaServerCapabilities {
        get async { await client.capabilities }
    }

    static var kind: MediaServerKind {
        get async { await client.serverKind }
    }

    /// Point the session at a different backend. Stub kinds throw on use.
    static func activate(kind: MediaServerKind) {
        switch kind {
        case .silo:
            client = SiloMediaServerAdapter.shared
        case .jellyfin:
            client = UnsupportedMediaServerClient(kind: .jellyfin)
        case .plex:
            client = UnsupportedMediaServerClient(kind: .plex)
        case .emby:
            client = UnsupportedMediaServerClient(kind: .emby)
        }
    }

    /// Test-only swap of the active ``MediaServerClient`` (stub wire / tokens).
    static func useClientForTesting(_ newClient: any MediaServerClient) {
        client = newClient
    }

    /// Restore the production Silo adapter after a test.
    static func resetClientAfterTesting() {
        client = SiloMediaServerAdapter.shared
    }

    /// Default production Silo wire facade (adapter-internal / transitional).
    /// Prefer ``MediaServerGate/silo`` from UI.
    static var silo: SiloAPI { .shared }
}

/// Placeholder client for server kinds without an adapter yet.
actor UnsupportedMediaServerClient: MediaServerClient {
    let serverKind: MediaServerKind
    let capabilities: MediaServerCapabilities

    init(kind: MediaServerKind) {
        self.serverKind = kind
        self.capabilities = .capabilities(for: kind)
    }

    func currentServerURL() async -> String { "" }
    func currentAccessToken() async -> String? { nil }
    func currentProfileID() async -> String? { nil }

    func currentAuthSession() async throws -> KyroAuthSession {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func homeRows() async throws -> [KyroHomeRow] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func homeSectionsDocument() async throws -> SectionsResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func libraries() async throws -> [KyroLibrary] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func librariesDocument() async throws -> LibrariesResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func item(id: KyroItemID) async throws -> KyroMediaItem {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func itemDetailDocument(contentId: String, libraryId: Int?) async throws -> ItemDetail {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func search(query: String, limit: Int) async throws -> [KyroMediaItem] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func searchPage(query: String, type: String?, limit: Int, cursor: String?) async throws -> KyroCatalogPage {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func similarItems(id: KyroItemID, limit: Int) async throws -> [KyroMediaItem] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func favoriteItems() async throws -> [KyroMediaItem] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func watchlistItems() async throws -> [KyroMediaItem] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func seasons(seriesID: KyroItemID) async throws -> [KyroSeasonSummary] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func seasonsDocument(seriesId: String, libraryId: Int?) async throws -> SeasonsResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func episodes(seriesID: KyroItemID, seasonNumber: Int) async throws -> [KyroEpisode] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func episodesDocument(seriesId: String, seasonNumber: Int, libraryId: Int?) async throws -> EpisodesResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func catalogPageDocument(_ query: APIv2CatalogQuery) async throws -> CatalogListPage {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func nextCatalogPageDocument(_ continuation: APIv2CatalogContinuation) async throws -> CatalogListPage {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func librarySectionsDocument(libraryId: Int) async throws -> APIv2LibrarySectionsRead {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func libraryCollectionsDocument(libraryId: Int) async throws -> LibraryCollectionsResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func personalCollectionsDocument() async throws -> CollectionsResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func collectionItemsDocument(collectionId: String) async throws -> CatalogResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func collectionCapabilities() async throws -> APIv2CollectionCapabilities {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func createCollection(name: String) async throws -> UserCollection {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func createCollectionGroup(name: String) async throws -> CollectionGroup {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func collectionEditor(id: String) async throws -> CollectionEditor<UserCollection> {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func collectionGroupEditor(id: String) async throws -> CollectionEditor<CollectionGroup> {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func moveCollection(_ version: CollectionEditVersion, toGroupId groupId: String?) async throws -> UserCollection {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func renameCollectionGroup(_ version: CollectionEditVersion, name: String) async throws -> CollectionGroup {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func deleteCollection(_ version: CollectionEditVersion) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func deleteCollectionGroup(_ version: CollectionEditVersion) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func householdProfileList() async throws -> HouseholdProfileList {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func listProfiles() async throws -> [UserProfile] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func verifyProfileSelection(profileId: String, pin: String?) async throws -> String? {
        throw MediaServerClientError.unsupportedServer(serverKind)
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
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func updateProfile(profileId: String, body: UpdateProfileBody) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func person(id: String) async throws -> Person {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func refreshPerson(id: String) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func boxSet(id: String, libraryId: Int) async throws -> CatalogBoxSetDetail {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func itemBoxSet(contentId: String, libraryId: Int?) async throws -> CatalogBoxSetDetail? {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func searchBoxSets(query: String, limit: Int) async throws -> [CatalogBoxSet] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func requestTrailersRefresh(contentId: String) async throws -> TrailerRefreshResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func themeSongsCapability() async throws -> APIv2ThemeSongsCapability {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func themePlayback(ownerId: String, themeId: String) async throws -> ThemeMusicGrant {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func recommendationsDiscover() async throws -> SectionsResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func recommendationsDiscoverRows() async throws -> [KyroHomeRow] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func calendarEvents(
        start: String,
        end: String,
        filter: String,
        timezone: String
    ) async throws -> CalendarResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func catalogLetters(_ query: APIv2CatalogQuery) async throws -> APIv2CatalogLetters? {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func catalogFilters(libraryId: Int?, includeTechnical: Bool) async throws -> APIv2CatalogFilters {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func searchPeople(query: String, mediaScope: String?, limit: Int) async throws -> [Person] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func catalogSearchFeatures() async throws -> CatalogSearchFeatures {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func shownRatingSources() async throws -> Set<String> {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func homeSectionItemLimitMax() async throws -> (serverID: String, max: Int?) {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func imageSizeCapability() async throws -> ImageSizeCapabilityResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func currentUser() async throws -> UserInfo {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func shuffleCapability() async throws -> APIv2ShuffleCapability {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func createShuffle(scope: ShuffleScopeRequest) async throws -> APIv2Shuffle {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func shuffle(id: String) async throws -> APIv2Shuffle {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func advanceShuffle(id: String, fromContentId: String) async throws -> APIv2Shuffle {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func skipShuffleItem(id: String, nextContentId: String) async throws -> APIv2Shuffle {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func deleteShuffle(id: String) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func preparePlayback(_ request: KyroPlaybackRequest) async throws -> KyroPlaybackSession {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func watchDetail(id: KyroItemID) async throws -> KyroWatchDetail {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func watchDetailDocument(contentId: String, libraryId: Int?) async throws -> WatchDetail {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func watchTrickplay(contentId: String, fileId: Int) async throws -> ServerTrickplay {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }


    func getContractCapabilities(
        requestIdentity: HTTPRequestIdentity?
    ) async -> SettingsCapabilitiesResult {
        .failed(.transport(description: "unsupported server"))
    }

    func overlayConfig(requestIdentity: HTTPRequestIdentity?) async throws -> APIv2OverlayConfig {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func getEffectiveValues(
        keys: [SettingKey],
        libraryIds: [Int],
        seriesIds: [String],
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> EffectiveSettingValuesResponse {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func putValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        value: SettingJSONValue,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> StoredSettingValue {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func putNavigationShortcutItem(
        _ item: PrimaryMenuItem,
        present: Bool,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws -> StoredSettingValue {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func deleteValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        profileId: String?,
        requestIdentity: HTTPRequestIdentity?
    ) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func requestsStatus() async throws -> RequestsFeatureStatus {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func requestsSearch(query: String, mediaType: RequestMediaType, page: Int) async throws -> RequestMediaPage {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func requestsDiscover() async throws -> RequestDiscoverLayout {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func requestsDiscoverRow(key: String, page: Int) async throws -> RequestDiscoverySection {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func requestsDetail(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestMediaDetail {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func createRequest(_ input: CreateRequestInput) async throws -> MediaRequest {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func myRequests() async throws -> [MediaRequest] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func cancelRequest(id: String, reason: String?) async throws -> MediaRequest {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func removeFailedRequest(id: String) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func followRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws -> RequestState {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func unfollowRequestMedia(mediaType: RequestMediaType, tmdbId: Int) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func dismissContinueWatching(itemID: KyroItemID, progressUpdatedAt: String) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func dismissNextUp(itemID: KyroItemID, seriesID: KyroItemID) async throws {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }
}
