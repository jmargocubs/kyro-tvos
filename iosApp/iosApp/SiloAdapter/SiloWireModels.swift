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
    let sortOrder: Int?
    let posterUrl: String?

    enum CodingKeys: String, CodingKey {
        case id, name, type
        case sortOrder = "sort_order"
        case posterUrl = "poster_url"
    }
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
/// Artwork fields use ``ArtworkURL`` so relative paths resolve when decoded
/// through ``SiloWireHTTP.getArtworkDecoded`` (Home / library / Discover).
struct SiloWireCatalogItem: Decodable, Sendable {
    let contentId: String
    let type: String
    let title: String
    let seriesTitle: String?
    let year: Int?
    let overview: String?
    @ArtworkURL var posterUrl: String? = nil
    @ArtworkURL var backdropUrl: String? = nil
    @ArtworkURL var stillUrl: String? = nil
    @ArtworkURL var logoUrl: String? = nil
    let posterThumbhash: String?
    let backdropThumbhash: String?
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
    let seriesId: String?
    let tagline: String?
    let positionSeconds: Double?
    let durationSeconds: Double?
    let progressUpdatedAt: String?
    var posterIsEpisodeStill: Bool? = nil
    var backdropIsEpisodeStill: Bool? = nil
    var showStatus: String? = nil
    var lastAirDate: String? = nil
    var pendingTranslationLanguage: String? = nil
    var machineTranslatedFields: [String]? = nil

    enum CodingKeys: String, CodingKey {
        case contentId = "content_id"
        case type, title, year, overview, runtime, genres, tagline
        case seriesTitle = "series_title"
        case seriesId = "series_id"
        case posterUrl = "poster_url"
        case backdropUrl = "backdrop_url"
        case stillUrl = "still_url"
        case logoUrl = "logo_url"
        case posterThumbhash = "poster_thumbhash"
        case backdropThumbhash = "backdrop_thumbhash"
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
        case positionSeconds = "position_seconds"
        case durationSeconds = "duration_seconds"
        case progressUpdatedAt = "progress_updated_at"
        case posterIsEpisodeStill = "poster_is_episode_still"
        case backdropIsEpisodeStill = "backdrop_is_episode_still"
        case showStatus = "show_status"
        case lastAirDate = "last_air_date"
        case pendingTranslationLanguage = "pending_translation_language"
        case machineTranslatedFields = "machine_translated_fields"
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
    let sectionType: String?
    let featured: Bool?
    let itemLimit: Int?
    let totalCount: Int?
    let isCustom: Bool?
    let customized: Bool?
    let titleKey: String?
    let titleArgs: [String: String]?
    let items: [SiloWireCatalogItem]

    init(
        id: String,
        title: String,
        sectionType: String? = nil,
        featured: Bool? = nil,
        itemLimit: Int? = nil,
        totalCount: Int? = nil,
        isCustom: Bool? = nil,
        customized: Bool? = nil,
        titleKey: String? = nil,
        titleArgs: [String: String]? = nil,
        items: [SiloWireCatalogItem] = []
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
        self.items = items
    }

    enum CodingKeys: String, CodingKey {
        case id, title, featured, items
        case sectionType = "section_type"
        case itemLimit = "item_limit"
        case totalCount = "total_count"
        case isCustom = "is_custom"
        case customized
        case titleKey = "title_key"
        case titleArgs = "title_args"
    }
}

struct SiloWireHomeSectionsResponse: Decodable, Sendable {
    let sections: [SiloWireHomeSection]
}

/// Cursor page for `POST /api/v2/catalog/query` search results.
struct SiloWireCatalogSearchPage: Decodable, Sendable {
    let items: [SiloWireCatalogItem]
    let total: Int?
    let totalExact: Bool?
    let page: SiloWirePageInfo?

    enum CodingKeys: String, CodingKey {
        case items, total, page
        case totalExact = "total_exact"
    }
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
