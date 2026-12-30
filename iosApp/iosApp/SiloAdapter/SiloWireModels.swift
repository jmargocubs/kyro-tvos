import Foundation

// Clean-room Silo Server wire models for the Kyro MediaServerClient catalog slice.
//
// Source of truth: Silo public OpenAPI (`contracts/api/v2/openapi.json`) and
// `/api/v2` behavior — NOT Silo Apple client source. Field names match the
// published JSON contract. Types here are Kyro-authored decoder shapes for
// that contract; they intentionally do not mirror Silo Apple's APIv2* layout.

// MARK: - Account

struct SiloWireAccount: Decodable, Sendable {
    let id: String
    let username: String
    let role: String?
}

// MARK: - Libraries

struct SiloWireUserLibrary: Decodable, Sendable {
    let id: String
    let name: String
    let type: String
}

struct SiloWireUserLibraryPage: Decodable, Sendable {
    let items: [SiloWireUserLibrary]
    let page: SiloWirePageInfo?
}

// MARK: - Catalog cards

struct SiloWireUserState: Decodable, Sendable {
    let played: Bool?
    let isFavorite: Bool?
    let inWatchlist: Bool?

    enum CodingKeys: String, CodingKey {
        case played
        case isFavorite = "is_favorite"
        case inWatchlist = "in_watchlist"
    }
}

struct SiloWireWatchRollup: Decodable, Sendable {
    let played: Bool?
    let positionSeconds: Double?
    let durationSeconds: Double?

    enum CodingKeys: String, CodingKey {
        case played
        case positionSeconds = "position_seconds"
        case durationSeconds = "duration_seconds"
    }
}

/// OpenAPI overlay summary on catalog cards (`overlay_summary`).
struct SiloWireOverlaySummary: Decodable, Sendable {
    let resolution: String?
    let hdr: String?
    let audio: String?
    let audioChannels: String?
    let videoCodec: String?
    let container: String?
    let aspectRatio: String?
    let releaseType: String?
    let edition: String?
    let multiAudio: Bool?
    let multiSub: Bool?

    enum CodingKeys: String, CodingKey {
        case resolution, hdr, audio, container, edition
        case audioChannels = "audio_channels"
        case videoCodec = "video_codec"
        case aspectRatio = "aspect_ratio"
        case releaseType = "release_type"
        case multiAudio = "multi_audio"
        case multiSub = "multi_sub"
    }
}

/// Subset of OpenAPI `CatalogItem` / section card fields Kyro needs today.
struct SiloWireCatalogItem: Decodable, Sendable {
    let contentId: String
    let type: String
    let title: String
    let seriesTitle: String?
    let year: Int?
    let overview: String?
    let posterUrl: String?
    let backdropUrl: String?
    let stillUrl: String?
    let posterThumbhash: String?
    let runtime: Int?
    let genres: [String]?
    let contentRating: String?
    let ratingImdb: Double?
    let ratingTmdb: Double?
    let ratingRtCritic: Int?
    let ratingRtAudience: Int?
    let overlaySummary: SiloWireOverlaySummary?
    let userState: SiloWireUserState?
    let userData: SiloWireWatchRollup?
    let seasonNumber: Int?
    let episodeNumber: Int?
    let tagline: String?

    enum CodingKeys: String, CodingKey {
        case contentId = "content_id"
        case type, title, year, overview, runtime, genres, tagline
        case seriesTitle = "series_title"
        case posterUrl = "poster_url"
        case backdropUrl = "backdrop_url"
        case stillUrl = "still_url"
        case posterThumbhash = "poster_thumbhash"
        case contentRating = "content_rating"
        case ratingImdb = "rating_imdb"
        case ratingTmdb = "rating_tmdb"
        case ratingRtCritic = "rating_rt_critic"
        case ratingRtAudience = "rating_rt_audience"
        case overlaySummary = "overlay_summary"
        case userState = "user_state"
        case userData = "user_data"
        case seasonNumber = "season_number"
        case episodeNumber = "episode_number"
    }
}

struct SiloWireCatalogItemPage: Decodable, Sendable {
    let items: [SiloWireCatalogItem]
    let page: SiloWirePageInfo?
}

struct SiloWirePageInfo: Decodable, Sendable {
    let hasMore: Bool
    let nextCursor: String?

    enum CodingKeys: String, CodingKey {
        case hasMore = "has_more"
        case nextCursor = "next_cursor"
    }
}

// MARK: - Home

struct SiloWireHomeSection: Decodable, Sendable {
    let id: String
    let title: String
    let items: [SiloWireCatalogItem]
}

struct SiloWireHomeSectionsResponse: Decodable, Sendable {
    let sections: [SiloWireHomeSection]
}

// MARK: - Detail / seasons / episodes / watch

struct SiloWireCatalogItemDetail: Decodable, Sendable {
    let contentId: String
    let type: String
    let title: String
    let tagline: String?
    let year: Int?
    let overview: String?
    let posterUrl: String?
    let backdropUrl: String?
    let runtime: Int?
    let genres: [String]?
    let userState: SiloWireUserState?

    enum CodingKeys: String, CodingKey {
        case contentId = "content_id"
        case type, title, tagline, year, overview, runtime, genres
        case posterUrl = "poster_url"
        case backdropUrl = "backdrop_url"
        case userState = "user_state"
    }
}

struct SiloWireSeason: Decodable, Sendable {
    let contentId: String
    let seasonNumber: Int
    let title: String?
    let episodeCount: Int?
    let isSpecials: Bool?
    let posterUrl: String?

    enum CodingKeys: String, CodingKey {
        case contentId = "content_id"
        case seasonNumber = "season_number"
        case title
        case episodeCount = "episode_count"
        case isSpecials = "is_specials"
        case posterUrl = "poster_url"
    }
}

struct SiloWireSeasonPage: Decodable, Sendable {
    let items: [SiloWireSeason]
    let page: SiloWirePageInfo?
}

struct SiloWireEpisode: Decodable, Sendable {
    let contentId: String
    let seasonNumber: Int
    let episodeNumber: Int
    let title: String?
    let overview: String?
    let runtime: Int?
    let stillUrl: String?
    let userData: SiloWireWatchRollup?

    enum CodingKeys: String, CodingKey {
        case contentId = "content_id"
        case seasonNumber = "season_number"
        case episodeNumber = "episode_number"
        case title, overview, runtime
        case stillUrl = "still_url"
        case userData = "user_data"
    }
}

struct SiloWireEpisodePage: Decodable, Sendable {
    let items: [SiloWireEpisode]
    let page: SiloWirePageInfo?
}

struct SiloWireWatchFileVersion: Decodable, Sendable {
    let fileId: String
    let durationSeconds: Int?

    enum CodingKeys: String, CodingKey {
        case fileId = "file_id"
        case durationSeconds = "duration_seconds"
    }
}

struct SiloWireWatchDetail: Decodable, Sendable {
    let contentId: String
    let title: String
    let versions: [SiloWireWatchFileVersion]
    let userData: SiloWireWatchRollup?

    enum CodingKeys: String, CodingKey {
        case contentId = "content_id"
        case title, versions
        case userData = "user_data"
    }
}

// MARK: - Catalog query body

struct SiloWireCatalogQueryBody: Encodable, Sendable {
    var q: String?
    var limit: Int?
    var type: String?
    var cursor: String?
}

/// OpenAPI `HomeDismissal` body for `PUT /api/v2/home/dismissals/{surface}/{item_id}`.
struct SiloWireHomeDismissal: Encodable, Sendable {
    var progressUpdatedAt: String?
    var seriesId: String?

    enum CodingKeys: String, CodingKey {
        case progressUpdatedAt = "progress_updated_at"
        case seriesId = "series_id"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(progressUpdatedAt, forKey: .progressUpdatedAt)
        try container.encodeIfPresent(seriesId, forKey: .seriesId)
    }
}
