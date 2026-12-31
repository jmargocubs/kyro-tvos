import Foundation

// MARK: - Kyro-owned domain models
//
// These types describe media the way *Kyro X* thinks about it. They are
// deliberately free of Silo/APIv2 wire names. Adapters map server DTOs into
// these shapes (and back when mutating). Existing screens may keep using
// legacy `BrowseItem` / `APIv2*` types until their call sites migrate.

/// Stable identifier for a library on any backend.
struct KyroLibraryID: Hashable, Sendable, Codable {
    let rawValue: String
}

/// Stable identifier for a catalog title, episode, or other playable item.
struct KyroItemID: Hashable, Sendable, Codable {
    let rawValue: String
}

enum KyroMediaKind: String, Sendable, Codable, Hashable {
    case movie
    case series
    case episode
    case season
    case musicAlbum
    case musicTrack
    case audiobook
    case podcast
    case liveChannel
    case collection
    case person
    case unknown
}

struct KyroLibrary: Identifiable, Hashable, Sendable, Codable {
    var id: KyroLibraryID
    var name: String
    var kind: KyroMediaKind
    var itemCount: Int?
}

/// Tech badges a catalog card may show (resolution, HDR, audio, …).
struct KyroTechOverlay: Hashable, Sendable, Codable {
    var resolution: String?
    var hdr: String?
    var audio: String?
    var audioChannels: String?
    var videoCodec: String?
    var container: String?
    var aspectRatio: String?
    var releaseType: String?
    var edition: String?
    var multiAudio: Bool?
    var multiSub: Bool?
}

struct KyroMediaItem: Identifiable, Hashable, Sendable, Codable {
    var id: KyroItemID
    var kind: KyroMediaKind
    var title: String
    var subtitle: String?
    var year: Int?
    var overview: String?
    var posterURL: URL?
    var backdropURL: URL?
    var logoURL: URL?
    var posterThumbhash: String?
    var backdropThumbhash: String?
    var runtimeMinutes: Int?
    var genres: [String]
    var contentRating: String?
    var ratingImdb: Double?
    var ratingTmdb: Double?
    var ratingRtCritic: Int?
    var ratingRtAudience: Int?
    var overlay: KyroTechOverlay?
    var played: Bool
    var isFavorite: Bool
    var inWatchlist: Bool
    /// Opaque backend payload key when an adapter needs round-trip identity.
    var backendRef: String?

    // Catalog / history card fields (parity with SiloWireCatalogItem / BrowseItem rows).
    var seriesID: KyroItemID?
    var seriesTitle: String?
    var seasonNumber: Int?
    var episodeNumber: Int?
    var positionSeconds: Double?
    var durationSeconds: Double?
    var progressUpdatedAt: String?
    var posterIsEpisodeStill: Bool?
    /// Whether `backdropURL` is this episode's still (vs series art).
    var backdropIsEpisodeStill: Bool?
    /// Profile metadata language still missing on this card's description.
    var pendingTranslationLanguage: String?
    /// Localized fields ("overview", "tagline") machine-translated by AI.
    var machineTranslatedFields: [String]?
    /// Transitional box-set payload when a card stands for a collection.
    var boxSet: CatalogBoxSet?
    /// Series airing state for year-range captions (`returning` / `ended` / …).
    var showStatus: String?
    /// Series last air date (`YYYY-MM-DD`) for year-range captions.
    var lastAirDate: String?

    init(
        id: KyroItemID,
        kind: KyroMediaKind,
        title: String,
        subtitle: String? = nil,
        year: Int? = nil,
        overview: String? = nil,
        posterURL: URL? = nil,
        backdropURL: URL? = nil,
        logoURL: URL? = nil,
        posterThumbhash: String? = nil,
        backdropThumbhash: String? = nil,
        runtimeMinutes: Int? = nil,
        genres: [String] = [],
        contentRating: String? = nil,
        ratingImdb: Double? = nil,
        ratingTmdb: Double? = nil,
        ratingRtCritic: Int? = nil,
        ratingRtAudience: Int? = nil,
        overlay: KyroTechOverlay? = nil,
        played: Bool = false,
        isFavorite: Bool = false,
        inWatchlist: Bool = false,
        backendRef: String? = nil,
        seriesID: KyroItemID? = nil,
        seriesTitle: String? = nil,
        seasonNumber: Int? = nil,
        episodeNumber: Int? = nil,
        positionSeconds: Double? = nil,
        durationSeconds: Double? = nil,
        progressUpdatedAt: String? = nil,
        posterIsEpisodeStill: Bool? = nil,
        backdropIsEpisodeStill: Bool? = nil,
        pendingTranslationLanguage: String? = nil,
        machineTranslatedFields: [String]? = nil,
        boxSet: CatalogBoxSet? = nil,
        showStatus: String? = nil,
        lastAirDate: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.year = year
        self.overview = overview
        self.posterURL = posterURL
        self.backdropURL = backdropURL
        self.logoURL = logoURL
        self.posterThumbhash = posterThumbhash
        self.backdropThumbhash = backdropThumbhash
        self.runtimeMinutes = runtimeMinutes
        self.genres = genres
        self.contentRating = contentRating
        self.ratingImdb = ratingImdb
        self.ratingTmdb = ratingTmdb
        self.ratingRtCritic = ratingRtCritic
        self.ratingRtAudience = ratingRtAudience
        self.overlay = overlay
        self.played = played
        self.isFavorite = isFavorite
        self.inWatchlist = inWatchlist
        self.backendRef = backendRef
        self.seriesID = seriesID
        self.seriesTitle = seriesTitle
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.positionSeconds = positionSeconds
        self.durationSeconds = durationSeconds
        self.progressUpdatedAt = progressUpdatedAt
        self.posterIsEpisodeStill = posterIsEpisodeStill
        self.backdropIsEpisodeStill = backdropIsEpisodeStill
        self.pendingTranslationLanguage = pendingTranslationLanguage
        self.machineTranslatedFields = machineTranslatedFields
        self.boxSet = boxSet
        self.showStatus = showStatus
        self.lastAirDate = lastAirDate
    }

    /// Wire / filter type string used by legacy card helpers (`movie`, `series`, …).
    /// Box-set cards keep the catalog `box_set` key so existing helpers match.
    var mediaTypeKey: String {
        if boxSet != nil { return "box_set" }
        return kind.rawValue
    }

    /// Shared by `EpisodeCaptionSource` card helpers.
    var type: String { mediaTypeKey }

    var contentId: String { id.rawValue }
    var seriesId: String? { seriesID?.rawValue }
    var isAudiobook: Bool { kind == .audiobook }
    var isEpisode: Bool { kind == .episode }
    var isEpisodeItem: Bool { isEpisode }
    var isBoxSet: Bool { boxSet != nil }
    var isDirectlyPlayable: Bool {
        switch kind {
        case .movie, .audiobook, .episode, .musicTrack, .podcast:
            return true
        default:
            return false
        }
    }

    var posterURLString: String { posterURL?.absoluteString ?? "" }
    var posterUrl: String? { posterURL?.absoluteString }
    var backdropURLString: String? { backdropURL?.absoluteString }
    var backdropUrl: String? { backdropURL?.absoluteString }
    var logoUrl: String? { logoURL?.absoluteString }

    var userState: MediaItemUserState {
        MediaItemUserState(played: played, isFavorite: isFavorite, inWatchlist: inWatchlist)
    }

    /// Flat overlay bag for `MediaCard` badges.
    var cardOverlayData: OverlayData {
        var data = OverlayData()
        if let overlay {
            data.resolution = overlay.resolution
            data.hdr = overlay.hdr
            data.audio = overlay.audio
            data.audioChannels = overlay.audioChannels
            data.videoCodec = overlay.videoCodec
            data.container = overlay.container
            data.aspectRatio = overlay.aspectRatio
            data.releaseType = overlay.releaseType
            data.edition = overlay.edition
            data.multiAudio = overlay.multiAudio
            data.multiSub = overlay.multiSub
        }
        data.ratingImdb = ratingImdb
        data.ratingTmdb = ratingTmdb
        data.ratingRtCritic = ratingRtCritic
        data.ratingRtAudience = ratingRtAudience
        data.contentRating = contentRating
        data.year = year
        data.runtime = runtimeMinutes
        data.showStatus = showStatus
        return data
    }

    mutating func apply(userState state: MediaItemUserState) {
        played = state.played
        isFavorite = state.isFavorite
        inWatchlist = state.inWatchlist
    }
}

/// Series season row for detail rails / download pickers.
/// Nested watch rollup is Kyro-owned (`KyroSeasonUserData`).
struct KyroSeasonSummary: Identifiable, Hashable, Sendable, Codable {
    var id: KyroItemID
    var seriesID: KyroItemID?
    var seasonNumber: Int
    var name: String
    var title: String?
    var overview: String?
    var airDate: String?
    var episodeCount: Int
    var isSpecials: Bool?
    var posterURL: URL?
    var posterThumbhash: String?
    var userData: KyroSeasonUserData?
    var machineTranslatedFields: [String]?

    /// Wire/content id used by existing detail and download call sites.
    var contentId: String { id.rawValue }

    var posterUrl: String? { posterURL?.absoluteString }

    /// Consistent label for season pickers and episode-section headings.
    var downloadDisplayName: String {
        if isSpecials == true || seasonNumber == 0 {
            return title ?? name
        }
        return name
    }

    init(
        id: KyroItemID,
        seriesID: KyroItemID? = nil,
        seasonNumber: Int,
        name: String,
        title: String? = nil,
        overview: String? = nil,
        airDate: String? = nil,
        episodeCount: Int = 0,
        isSpecials: Bool? = nil,
        posterURL: URL? = nil,
        posterThumbhash: String? = nil,
        userData: KyroSeasonUserData? = nil,
        machineTranslatedFields: [String]? = nil
    ) {
        self.id = id
        self.seriesID = seriesID
        self.seasonNumber = seasonNumber
        self.name = name
        self.title = title
        self.overview = overview
        self.airDate = airDate
        self.episodeCount = episodeCount
        self.isSpecials = isSpecials
        self.posterURL = posterURL
        self.posterThumbhash = posterThumbhash
        self.userData = userData
        self.machineTranslatedFields = machineTranslatedFields
    }
}

/// Episode row for series detail / rails.
/// Nested user-data / episode-file summaries are Kyro-owned.
struct KyroEpisode: Identifiable, Hashable, Sendable, Codable {
    var id: KyroItemID
    var seriesID: KyroItemID?
    var seriesTitle: String?
    var seasonNumber: Int
    var episodeNumber: Int
    var title: String
    var overview: String?
    var airDate: String?
    var runtimeMinutes: Int?
    var imdbId: String?
    var tmdbId: String?
    var tvdbId: String?
    var stillIsEpisodeStill: Bool?
    var posterURL: URL?
    var stillThumbhash: String?
    var userData: KyroLeafItemUserData?
    var files: [KyroEpisodeFile]?
    var machineTranslatedFields: [String]?
    var pendingTranslationLanguage: String?

    var contentId: String { id.rawValue }
    var runtime: Int? { runtimeMinutes }
    var stillUrl: String? { posterURL?.absoluteString }
    var positionSeconds: Double? { userData?.positionSeconds }
    var durationSeconds: Double? { userData?.durationSeconds }
    var played: Bool { userData?.played ?? false }

    init(
        id: KyroItemID,
        seriesID: KyroItemID? = nil,
        seriesTitle: String? = nil,
        seasonNumber: Int,
        episodeNumber: Int,
        title: String,
        overview: String? = nil,
        airDate: String? = nil,
        runtimeMinutes: Int? = nil,
        imdbId: String? = nil,
        tmdbId: String? = nil,
        tvdbId: String? = nil,
        stillIsEpisodeStill: Bool? = nil,
        posterURL: URL? = nil,
        stillThumbhash: String? = nil,
        userData: KyroLeafItemUserData? = nil,
        files: [KyroEpisodeFile]? = nil,
        machineTranslatedFields: [String]? = nil,
        pendingTranslationLanguage: String? = nil
    ) {
        self.id = id
        self.seriesID = seriesID
        self.seriesTitle = seriesTitle
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.title = title
        self.overview = overview
        self.airDate = airDate
        self.runtimeMinutes = runtimeMinutes
        self.imdbId = imdbId
        self.tmdbId = tmdbId
        self.tvdbId = tvdbId
        self.stillIsEpisodeStill = stillIsEpisodeStill
        self.posterURL = posterURL
        self.stillThumbhash = stillThumbhash
        self.userData = userData
        self.files = files
        self.machineTranslatedFields = machineTranslatedFields
        self.pendingTranslationLanguage = pendingTranslationLanguage
    }
}

/// Cached seasons collection for a series (ResponseCache / snapshots).
struct KyroSeasonsPage: Codable, Sendable, Equatable {
    var seasons: [KyroSeasonSummary]
    init(seasons: [KyroSeasonSummary]) { self.seasons = seasons }
}

/// Cached episodes collection for one season.
struct KyroEpisodesPage: Codable, Sendable, Equatable {
    var episodes: [KyroEpisode]
    init(episodes: [KyroEpisode]) { self.episodes = episodes }

    var sortedEpisodes: [KyroEpisode] {
        episodes.sorted { $0.episodeNumber < $1.episodeNumber }
    }
}

extension Array where Element == KyroSeasonSummary {
    var librarySeasonCount: Int {
        filter { $0.isSpecials != true && $0.seasonNumber != 0 }.count
    }

    func sortedForDisplay() -> [KyroSeasonSummary] {
        sorted { lhs, rhs in
            let lhsSpecials = lhs.isSpecials == true || lhs.seasonNumber == 0
            let rhsSpecials = rhs.isSpecials == true || rhs.seasonNumber == 0
            if lhsSpecials != rhsSpecials { return lhsSpecials }
            if lhs.seasonNumber != rhs.seasonNumber { return lhs.seasonNumber < rhs.seasonNumber }
            if (lhs.title ?? "") != (rhs.title ?? "") { return (lhs.title ?? "") < (rhs.title ?? "") }
            return lhs.contentId < rhs.contentId
        }
    }

    func preferredResumeSeason() -> KyroSeasonSummary? {
        if let inProgress = first(where: { ($0.userData?.inProgressCount ?? 0) > 0 }) {
            return inProgress
        }
        if let partial = first(where: {
            guard let ud = $0.userData else { return false }
            let watched = ud.watchedCount ?? 0
            return watched > 0 && watched < $0.episodeCount
        }) {
            return partial
        }
        let regular = filter { !($0.isSpecials == true || $0.seasonNumber == 0) }
        let isUnplayed: (KyroSeasonSummary) -> Bool = { !($0.userData?.played ?? false) }
        if let firstUnplayed = regular.first(where: isUnplayed) ?? first(where: isUnplayed) {
            return firstUnplayed
        }
        return regular.first ?? first
    }
}

extension Array where Element == KyroEpisode {
    func preferredResumeEpisode() -> KyroEpisode? {
        first { $0.userData?.isInProgress == true }
            ?? first { !($0.userData?.played ?? false) }
            ?? first
    }
}

/// Full catalog detail for a title page (movie / series / audiobook / …).
/// Nested detail models are Kyro-owned (`MediaServer/KyroDetailNests.swift`,
/// `KyroFileModels.swift`). Wire OpenAPI DTOs map in `SiloDomainMapping`.
struct KyroItemDetail: Identifiable, Hashable, Sendable, Codable {
    var id: KyroItemID
    var kind: KyroMediaKind
    /// Wire/page type key (`movie`, `series`, `audiobook`, …) preserved from
    /// the catalog document so existing `SiloMediaType` / page branches match.
    var mediaTypeKey: String
    var status: String?
    var title: String
    var sortTitle: String?
    var originalTitle: String?
    var originalLanguage: String?
    var showStatus: String?
    var year: Int?
    var overview: String?
    var tagline: String?
    var runtime: Int?
    var contentRating: String?
    var advisoryAge: Int?
    var advisorySource: String?
    var genres: [String]?
    var ratingImdb: Double?
    var ratingTmdb: Double?
    var ratingRtCritic: Int?
    var ratingRtAudience: Int?
    var ratings: [DisplayRating]?
    var imdbId: String?
    var tmdbId: String?
    var tvdbId: String?
    var cast: [KyroCastMember]?
    var crew: [KyroCrewMember]?
    var studios: [String]?
    var networks: [String]?
    var countries: [String]?
    var releaseDate: String?
    var firstAirDate: String?
    var lastAirDate: String?
    var posterIsEpisodeStill: Bool?
    var backdropIsEpisodeStill: Bool?
    var posterURL: URL?
    var posterThumbhash: String?
    var backdropURL: URL?
    var backdropThumbhash: String?
    /// Parent-series artwork (optional; tvOS OpenAPI detail omits them today).
    var seriesPosterURL: URL?
    var seriesPosterThumbhash: String?
    var seriesBackdropURL: URL?
    var seriesBackdropThumbhash: String?
    var seasonPosterURL: URL?
    var seasonPosterThumbhash: String?
    var logoURL: URL?
    var seasonCount: Int?
    var seriesID: KyroItemID?
    var seriesTitle: String?
    var seasonNumber: Int?
    var episodeNumber: Int?
    var episodeCount: Int?
    var airDate: String?
    var isSpecials: Bool?
    var userData: KyroLeafItemUserData?
    var versions: [KyroFileVersion]?
    var playbackVariants: [KyroPlaybackVariant]?
    var subtitles: [KyroSubtitleInfoBasic]?
    var intro: KyroTimeRange?
    var credits: KyroTimeRange?
    var effectiveSubtitleLanguage: String?
    var hasWatchDetailSubtitlePolicy: Bool?
    var effectiveSubtitleMode: String?
    var effectiveShowForcedSubtitles: Bool?
    var effectiveSubtitleTrackSignature: KyroSubtitleTrackSignature?
    /// Tech badges (resolution / HDR / audio). Same shape as card `KyroTechOverlay`.
    var overlaySummary: KyroTechOverlay?
    var audiobook: KyroAudiobookDetail?
    var pendingTranslationLanguage: String?
    var videos: [KyroItemVideo]?
    var extras: [KyroItemExtra]?
    var machineTranslatedFields: [String]?
    var themes: ThemeSongSet?
    /// Personal star rating (optional; tvOS OpenAPI detail omits it today).
    var userRating: Int?

    var played: Bool
    var isFavorite: Bool
    var inWatchlist: Bool
    var notInterested: Bool?
    var watchedCount: Int?
    var unplayedCount: Int?
    /// Whether the catalog document included `user_state` (vs defaults only).
    var hasUserState: Bool

    init(
        id: KyroItemID,
        kind: KyroMediaKind,
        mediaTypeKey: String? = nil,
        status: String? = nil,
        title: String,
        sortTitle: String? = nil,
        originalTitle: String? = nil,
        originalLanguage: String? = nil,
        showStatus: String? = nil,
        year: Int? = nil,
        overview: String? = nil,
        tagline: String? = nil,
        runtime: Int? = nil,
        contentRating: String? = nil,
        advisoryAge: Int? = nil,
        advisorySource: String? = nil,
        genres: [String]? = nil,
        ratingImdb: Double? = nil,
        ratingTmdb: Double? = nil,
        ratingRtCritic: Int? = nil,
        ratingRtAudience: Int? = nil,
        ratings: [DisplayRating]? = nil,
        imdbId: String? = nil,
        tmdbId: String? = nil,
        tvdbId: String? = nil,
        cast: [KyroCastMember]? = nil,
        crew: [KyroCrewMember]? = nil,
        studios: [String]? = nil,
        networks: [String]? = nil,
        countries: [String]? = nil,
        releaseDate: String? = nil,
        firstAirDate: String? = nil,
        lastAirDate: String? = nil,
        posterIsEpisodeStill: Bool? = nil,
        backdropIsEpisodeStill: Bool? = nil,
        posterURL: URL? = nil,
        posterThumbhash: String? = nil,
        backdropURL: URL? = nil,
        backdropThumbhash: String? = nil,
        seriesPosterURL: URL? = nil,
        seriesPosterThumbhash: String? = nil,
        seriesBackdropURL: URL? = nil,
        seriesBackdropThumbhash: String? = nil,
        seasonPosterURL: URL? = nil,
        seasonPosterThumbhash: String? = nil,
        logoURL: URL? = nil,
        seasonCount: Int? = nil,
        seriesID: KyroItemID? = nil,
        seriesTitle: String? = nil,
        seasonNumber: Int? = nil,
        episodeNumber: Int? = nil,
        episodeCount: Int? = nil,
        airDate: String? = nil,
        isSpecials: Bool? = nil,
        userData: KyroLeafItemUserData? = nil,
        versions: [KyroFileVersion]? = nil,
        playbackVariants: [KyroPlaybackVariant]? = nil,
        subtitles: [KyroSubtitleInfoBasic]? = nil,
        intro: KyroTimeRange? = nil,
        credits: KyroTimeRange? = nil,
        effectiveSubtitleLanguage: String? = nil,
        hasWatchDetailSubtitlePolicy: Bool? = nil,
        effectiveSubtitleMode: String? = nil,
        effectiveShowForcedSubtitles: Bool? = nil,
        effectiveSubtitleTrackSignature: KyroSubtitleTrackSignature? = nil,
        overlaySummary: KyroTechOverlay? = nil,
        audiobook: KyroAudiobookDetail? = nil,
        pendingTranslationLanguage: String? = nil,
        videos: [KyroItemVideo]? = nil,
        extras: [KyroItemExtra]? = nil,
        machineTranslatedFields: [String]? = nil,
        themes: ThemeSongSet? = nil,
        userRating: Int? = nil,
        played: Bool = false,
        isFavorite: Bool = false,
        inWatchlist: Bool = false,
        notInterested: Bool? = nil,
        watchedCount: Int? = nil,
        unplayedCount: Int? = nil,
        hasUserState: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.mediaTypeKey = mediaTypeKey ?? kind.rawValue
        self.status = status
        self.title = title
        self.sortTitle = sortTitle
        self.originalTitle = originalTitle
        self.originalLanguage = originalLanguage
        self.showStatus = showStatus
        self.year = year
        self.overview = overview
        self.tagline = tagline
        self.runtime = runtime
        self.contentRating = contentRating
        self.advisoryAge = advisoryAge
        self.advisorySource = advisorySource
        self.genres = genres
        self.ratingImdb = ratingImdb
        self.ratingTmdb = ratingTmdb
        self.ratingRtCritic = ratingRtCritic
        self.ratingRtAudience = ratingRtAudience
        self.ratings = ratings
        self.imdbId = imdbId
        self.tmdbId = tmdbId
        self.tvdbId = tvdbId
        self.cast = cast
        self.crew = crew
        self.studios = studios
        self.networks = networks
        self.countries = countries
        self.releaseDate = releaseDate
        self.firstAirDate = firstAirDate
        self.lastAirDate = lastAirDate
        self.posterIsEpisodeStill = posterIsEpisodeStill
        self.backdropIsEpisodeStill = backdropIsEpisodeStill
        self.posterURL = posterURL
        self.posterThumbhash = posterThumbhash
        self.backdropURL = backdropURL
        self.backdropThumbhash = backdropThumbhash
        self.seriesPosterURL = seriesPosterURL
        self.seriesPosterThumbhash = seriesPosterThumbhash
        self.seriesBackdropURL = seriesBackdropURL
        self.seriesBackdropThumbhash = seriesBackdropThumbhash
        self.seasonPosterURL = seasonPosterURL
        self.seasonPosterThumbhash = seasonPosterThumbhash
        self.logoURL = logoURL
        self.seasonCount = seasonCount
        self.seriesID = seriesID
        self.seriesTitle = seriesTitle
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.episodeCount = episodeCount
        self.airDate = airDate
        self.isSpecials = isSpecials
        self.userData = userData
        self.versions = versions
        self.playbackVariants = playbackVariants
        self.subtitles = subtitles
        self.intro = intro
        self.credits = credits
        self.effectiveSubtitleLanguage = effectiveSubtitleLanguage
        self.hasWatchDetailSubtitlePolicy = hasWatchDetailSubtitlePolicy
        self.effectiveSubtitleMode = effectiveSubtitleMode
        self.effectiveShowForcedSubtitles = effectiveShowForcedSubtitles
        self.effectiveSubtitleTrackSignature = effectiveSubtitleTrackSignature
        self.overlaySummary = overlaySummary
        self.audiobook = audiobook
        self.pendingTranslationLanguage = pendingTranslationLanguage
        self.videos = videos
        self.extras = extras
        self.machineTranslatedFields = machineTranslatedFields
        self.themes = themes
        self.userRating = userRating
        self.played = played
        self.isFavorite = isFavorite
        self.inWatchlist = inWatchlist
        self.notInterested = notInterested
        self.watchedCount = watchedCount
        self.unplayedCount = unplayedCount
        self.hasUserState = hasUserState
    }

    var contentId: String { id.rawValue }
    var type: String { mediaTypeKey }
    var seriesId: String? { seriesID?.rawValue }

    var isAudiobook: Bool {
        audiobook != nil || kind == .audiobook || SiloMediaType.isAudiobook(mediaTypeKey)
    }

    /// Missing forced-subtitle flag is on (watch/catalog contract default).
    var showsForcedSubtitles: Bool { effectiveShowForcedSubtitles ?? true }

    var displayRatings: [DisplayRating] {
        ratings ?? DisplayRating.fallback(imdb: ratingImdb, tmdb: ratingTmdb)
    }

    var posterUrl: String? { posterURL?.absoluteString }
    var backdropUrl: String? { backdropURL?.absoluteString }
    var seriesPosterUrl: String? { seriesPosterURL?.absoluteString }
    var seriesBackdropUrl: String? { seriesBackdropURL?.absoluteString }
    var seasonPosterUrl: String? { seasonPosterURL?.absoluteString }
    var logoUrl: String? { logoURL?.absoluteString }

    /// Profile flags when the document carried `user_state`; otherwise nil.
    /// tvOS `MediaItemUserState` only carries played / favorite / watchlist.
    var userState: MediaItemUserState? {
        guard hasUserState else { return nil }
        return MediaItemUserState(
            played: played,
            isFavorite: isFavorite,
            inWatchlist: inWatchlist
        )
    }

    mutating func apply(userState state: MediaItemUserState) {
        played = state.played
        isFavorite = state.isFavorite
        inWatchlist = state.inWatchlist
        hasUserState = true
    }

    /// Whether `/watch` adds versions and tracks to this item's page.
    var supportsPlaybackMetadata: Bool {
        mediaTypeKey != "series" && mediaTypeKey != "season" && mediaTypeKey != "episode"
    }

    /// Catalog payload with playback-only fields from `watchDetail` folded in.
    func applyingPlaybackMetadata(_ watchDetail: KyroWatchDetail) -> KyroItemDetail {
        var copy = self
        copy.versions = watchDetail.versions
        copy.subtitles = watchDetail.subtitles
        copy.intro = watchDetail.intro
        copy.credits = watchDetail.credits
        copy.effectiveSubtitleLanguage = watchDetail.effectiveSubtitleLanguage
        copy.hasWatchDetailSubtitlePolicy = true
        copy.effectiveSubtitleMode = watchDetail.effectiveSubtitleMode
        copy.effectiveShowForcedSubtitles = watchDetail.effectiveShowForcedSubtitles
        copy.effectiveSubtitleTrackSignature = watchDetail.effectiveSubtitleTrackSignature
        return copy
    }
}

/// Watch / playback-prep document. Versions / markers / subtitle-info /
/// user-data / track-signature nests are Kyro-owned.
struct KyroWatchDetail: Hashable, Sendable, Codable {
    var itemID: KyroItemID
    var mediaTypeKey: String
    var title: String
    var year: Int?
    var overview: String?
    var versions: [KyroFileVersion]
    var subtitles: [KyroSubtitleInfoBasic]?
    var intro: KyroTimeRange?
    var credits: KyroTimeRange?
    var recap: KyroTimeRange?
    var userData: KyroLeafItemUserData?
    var seriesID: KyroItemID?
    var seriesTitle: String?
    var seasonNumber: Int?
    var episodeNumber: Int?
    var effectiveSubtitleLanguage: String?
    var effectiveSubtitleMode: String?
    var effectiveShowForcedSubtitles: Bool?
    var effectiveSubtitleTrackSignature: KyroSubtitleTrackSignature?
    var streamURL: URL?
    var mediaSourceID: String?

    var contentId: String { itemID.rawValue }
    var type: String { mediaTypeKey }
    var seriesId: String? { seriesID?.rawValue }
    var startPositionSeconds: Double { userData?.positionSeconds ?? 0 }
    var runtimeSeconds: Double? {
        userData?.durationSeconds
            ?? versions.first?.duration.map(Double.init)
    }
    var showsForcedSubtitles: Bool { effectiveShowForcedSubtitles ?? true }

    init(
        itemID: KyroItemID,
        mediaTypeKey: String = "",
        title: String,
        year: Int? = nil,
        overview: String? = nil,
        versions: [KyroFileVersion] = [],
        subtitles: [KyroSubtitleInfoBasic]? = nil,
        intro: KyroTimeRange? = nil,
        credits: KyroTimeRange? = nil,
        recap: KyroTimeRange? = nil,
        userData: KyroLeafItemUserData? = nil,
        seriesID: KyroItemID? = nil,
        seriesTitle: String? = nil,
        seasonNumber: Int? = nil,
        episodeNumber: Int? = nil,
        effectiveSubtitleLanguage: String? = nil,
        effectiveSubtitleMode: String? = nil,
        effectiveShowForcedSubtitles: Bool? = nil,
        effectiveSubtitleTrackSignature: KyroSubtitleTrackSignature? = nil,
        streamURL: URL? = nil,
        mediaSourceID: String? = nil
    ) {
        self.itemID = itemID
        self.mediaTypeKey = mediaTypeKey
        self.title = title
        self.year = year
        self.overview = overview
        self.versions = versions
        self.subtitles = subtitles
        self.intro = intro
        self.credits = credits
        self.recap = recap
        self.userData = userData
        self.seriesID = seriesID
        self.seriesTitle = seriesTitle
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.effectiveSubtitleLanguage = effectiveSubtitleLanguage
        self.effectiveSubtitleMode = effectiveSubtitleMode
        self.effectiveShowForcedSubtitles = effectiveShowForcedSubtitles
        self.effectiveSubtitleTrackSignature = effectiveSubtitleTrackSignature
        self.streamURL = streamURL
        self.mediaSourceID = mediaSourceID
    }
}

/// Clean-room Home / For You / library shelf document for ResponseCache + snapshots.
struct KyroHomeDocument: Codable, Sendable, Equatable {
    var rows: [KyroHomeRow]
    init(rows: [KyroHomeRow]) { self.rows = rows }
}

struct KyroHomeRow: Identifiable, Hashable, Sendable, Codable {
    /// A row whose cards are collections rather than titles.
    static let collectionPostersType = "collection_posters"

    var id: String
    var title: String
    var sectionType: String
    var featured: Bool?
    var itemLimit: Int?
    var totalCount: Int?
    var isCustom: Bool?
    var customized: Bool?
    var titleKey: String?
    var titleArgs: [String: String]?
    /// Transitional collection cards (same payload shape as iOS `ResolvedSection.collections`).
    var collections: [SectionCollectionCard]
    var items: [KyroMediaItem]

    init(
        id: String,
        title: String,
        sectionType: String = "",
        featured: Bool? = nil,
        itemLimit: Int? = nil,
        totalCount: Int? = nil,
        isCustom: Bool? = nil,
        customized: Bool? = nil,
        titleKey: String? = nil,
        titleArgs: [String: String]? = nil,
        collections: [SectionCollectionCard] = [],
        items: [KyroMediaItem] = []
    ) {
        self.id = id
        self.title = title
        self.sectionType = sectionType
        self.featured = featured
        self.itemLimit = itemLimit
        self.totalCount = totalCount
        self.isCustom = isCustom
        self.customized = customized
        self.titleKey = titleKey
        self.titleArgs = titleArgs
        self.collections = collections
        self.items = items
    }

    /// Whether this row's cards are collections.
    var holdsCollections: Bool {
        sectionType == Self.collectionPostersType || !collections.isEmpty
    }

    /// Whether the row has anything to show.
    var hasCards: Bool {
        holdsCollections ? !collections.isEmpty : !items.isEmpty
    }

    /// Whether this section is featured (defaults to false if nil).
    var isFeatured: Bool { (featured ?? false) && !holdsCollections }

    var isContinueWatchingSection: Bool {
        let type = sectionType.lowercased()
        return type == "continue_watching" || type == "in_progress"
    }

    /// Rows whose cards Home can dismiss: Continue Watching, and Next Up
    /// when the profile shows it as its own row.
    var offersHomeDismissal: Bool {
        isContinueWatchingSection || sectionType.lowercased() == "next_up"
    }

    /// Whether the row already shows every card its full page would.
    /// tvOS has no `AppLanguage` title catalog; Explore-all gating still uses
    /// the shared Continue Watching limit heuristic.
    var showsWholeSection: Bool {
        guard isContinueWatchingSection, let totalCount else { return false }
        let sentLimit = itemLimit.flatMap { $0 > 0 ? $0 : nil } ?? SectionRowLimit.cards
        let limit = min(SectionRowLimit.cards, sentLimit)
        return items.count < limit && totalCount <= items.count
    }

    /// tvOS has no `AppLanguage.serverText`; prefer the server-sent title.
    func displayTitle(in locale: Locale) -> String {
        _ = locale
        return title
    }

    func displayTitle(language: String) -> String {
        _ = language
        return title
    }

    func replacingItems(_ items: [KyroMediaItem]) -> KyroHomeRow {
        var copy = self
        copy.items = items
        return copy
    }
}

/// One page of catalog/search results with an opaque continuation cursor.
struct KyroCatalogPage: Hashable, Sendable {
    var items: [KyroMediaItem]
    var cursor: String?
    var total: Int?
    var totalExact: Bool
}

/// Cacheable first-page catalog snapshot for browse / history / library grids.
struct KyroCatalogDocument: Codable, Hashable, Sendable {
    var items: [KyroMediaItem]
    var total: Int?
    var totalExact: Bool?
    var hasMore: Bool?

    init(
        items: [KyroMediaItem],
        total: Int? = nil,
        totalExact: Bool? = nil,
        hasMore: Bool? = nil
    ) {
        self.items = items
        self.total = total
        self.totalExact = totalExact
        self.hasMore = hasMore
    }
}

/// Live catalog list page for browse / history / person / collection screens.
/// `continuation` and `auth` remain wire handles until TokenStore is clean-room.
struct KyroCatalogListPage: Sendable {
    var items: [KyroMediaItem]
    var total: Int?
    var totalExact: Bool?
    var hasMore: Bool
    var continuation: APIv2CatalogContinuation?
    var startsOver: Bool
    var auth: CapturedOrdinaryRequestAuth

    var document: KyroCatalogDocument {
        KyroCatalogDocument(
            items: items,
            total: total,
            totalExact: totalExact,
            hasMore: hasMore
        )
    }
}

/// Library shelf rows plus the wire auth handle for owner checks during refill.
/// Built in catalog transport from OpenAPI library sections (SiloWire → Kyro).
struct KyroLibrarySectionsPage: Sendable {
    var rows: [KyroHomeRow]
    var auth: CapturedOrdinaryRequestAuth
}

struct KyroAuthSession: Hashable, Sendable, Codable {
    var serverURL: String
    var serverKind: MediaServerKind
    var userID: String?
    var username: String
    var isAdmin: Bool
    var profileID: String?
    var accessTokenPresent: Bool
}

struct KyroPlaybackRequest: Hashable, Sendable, Codable {
    var itemID: KyroItemID
    var startPositionSeconds: Double?
    var mediaSourceID: String?
}

struct KyroPlaybackSession: Hashable, Sendable, Codable {
    var itemID: KyroItemID
    var playURL: URL?
    var accessToken: String?
    var startPositionSeconds: Double
    var transcoding: Bool
    var backendSessionID: String?
}

enum MediaServerClientError: Error, LocalizedError, Sendable, Equatable {
    case unsupportedServer(MediaServerKind)
    case notSignedIn
    case notImplemented(String)
    case underlying(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedServer(let kind):
            return kind.unsupportedMessage
        case .notSignedIn:
            return "Sign in to a media server to continue."
        case .notImplemented(let feature):
            return "\(feature) is not available for this server yet."
        case .underlying(let message):
            return message
        }
    }
}
