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
    var posterThumbhash: String?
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

    init(
        id: KyroItemID,
        kind: KyroMediaKind,
        title: String,
        subtitle: String? = nil,
        year: Int? = nil,
        overview: String? = nil,
        posterURL: URL? = nil,
        backdropURL: URL? = nil,
        posterThumbhash: String? = nil,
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
        backendRef: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.year = year
        self.overview = overview
        self.posterURL = posterURL
        self.backdropURL = backdropURL
        self.posterThumbhash = posterThumbhash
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
    }

    /// Wire / filter type string used by legacy card helpers (`movie`, `series`, …).
    var mediaTypeKey: String { kind.rawValue }

    var isAudiobook: Bool { kind == .audiobook }
    var isEpisode: Bool { kind == .episode }
    var isDirectlyPlayable: Bool {
        switch kind {
        case .movie, .audiobook, .episode, .musicTrack, .podcast:
            return true
        default:
            return false
        }
    }

    var posterURLString: String { posterURL?.absoluteString ?? "" }
    var backdropURLString: String? { backdropURL?.absoluteString }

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
        return data
    }

    mutating func apply(userState state: MediaItemUserState) {
        played = state.played
        isFavorite = state.isFavorite
        inWatchlist = state.inWatchlist
    }
}

struct KyroSeasonSummary: Identifiable, Hashable, Sendable, Codable {
    var id: KyroItemID
    var seriesID: KyroItemID?
    var seasonNumber: Int
    var name: String
    var episodeCount: Int?
    var posterURL: URL?
}

struct KyroEpisode: Identifiable, Hashable, Sendable, Codable {
    var id: KyroItemID
    var seriesID: KyroItemID?
    var seriesTitle: String?
    var seasonNumber: Int?
    var episodeNumber: Int?
    var title: String
    var overview: String?
    var runtimeMinutes: Int?
    var posterURL: URL?
    var positionSeconds: Double?
    var durationSeconds: Double?
    var played: Bool
}

/// Lightweight playback-prep payload (stream URL + resume position).
/// Full Silo `WatchDetail` / APIv2 session wiring remains behind
/// ``MediaServerGate/silo`` until the player path is rewritten.
struct KyroWatchDetail: Hashable, Sendable, Codable {
    var itemID: KyroItemID
    var title: String
    var streamURL: URL?
    var startPositionSeconds: Double
    var runtimeSeconds: Double?
    var mediaSourceID: String?
}

struct KyroHomeRow: Identifiable, Hashable, Sendable, Codable {
    var id: String
    var title: String
    var items: [KyroMediaItem]
}

/// One page of catalog/search results with an opaque continuation cursor.
struct KyroCatalogPage: Hashable, Sendable {
    var items: [KyroMediaItem]
    var cursor: String?
    var total: Int?
    var totalExact: Bool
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
