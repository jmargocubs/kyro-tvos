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

struct KyroMediaItem: Identifiable, Hashable, Sendable, Codable {
    var id: KyroItemID
    var kind: KyroMediaKind
    var title: String
    var subtitle: String?
    var year: Int?
    var overview: String?
    var posterURL: URL?
    var backdropURL: URL?
    var runtimeMinutes: Int?
    var genres: [String]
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
        runtimeMinutes: Int? = nil,
        genres: [String] = [],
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
        self.runtimeMinutes = runtimeMinutes
        self.genres = genres
        self.played = played
        self.isFavorite = isFavorite
        self.inWatchlist = inWatchlist
        self.backendRef = backendRef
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
