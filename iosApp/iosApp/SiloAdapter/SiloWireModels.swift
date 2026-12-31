import Foundation

// Clean-room Silo Server wire models for the Kyro MediaServerClient catalog slice.
//
// Source of truth: Silo public OpenAPI (`contracts/api/v2/openapi.json`) and
// `/api/v2` behavior — NOT Silo Apple client source. Field names match the
// published JSON contract after ``JSONDecoder.keyDecodingStrategy =
// .convertFromSnakeCase`` (used by ``SiloWireHTTP`` and `HTTPClient`).
// Types here are Kyro-authored decoder shapes for that contract; they
// intentionally do not mirror Silo Apple's APIv2* layout.
//
// CodingKeys must use camelCase stringValues (synthesized or explicit without
// snake_case raw values). Pairing snake_case raw values with
// convertFromSnakeCase fails key lookup.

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
}

struct SiloWireWatchRollup: Decodable, Sendable {
    let played: Bool?
    let positionSeconds: Double?
    let durationSeconds: Double?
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
}

struct SiloWireCatalogItemPage: Decodable, Sendable {
    let items: [SiloWireCatalogItem]
    let page: SiloWirePageInfo?
}

struct SiloWirePageInfo: Decodable, Sendable {
    let hasMore: Bool
    let nextCursor: String?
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
}

struct SiloWireSeason: Decodable, Sendable {
    let contentId: String
    let seasonNumber: Int
    let title: String?
    let episodeCount: Int?
    let isSpecials: Bool?
    let posterUrl: String?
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
}

struct SiloWireEpisodePage: Decodable, Sendable {
    let items: [SiloWireEpisode]
    let page: SiloWirePageInfo?
}

struct SiloWireWatchFileVersion: Decodable, Sendable {
    let fileId: String
    let durationSeconds: Int?
}

struct SiloWireWatchDetail: Decodable, Sendable {
    let contentId: String
    let title: String
    let versions: [SiloWireWatchFileVersion]
    let userData: SiloWireWatchRollup?
}

// MARK: - Catalog query body

struct SiloWireCatalogQueryBody: Encodable, Sendable {
    var q: String?
    var limit: Int?
    var type: String?
    var cursor: String?
}

/// OpenAPI `HomeDismissal` body for `PUT /api/v2/home/dismissals/{surface}/{item_id}`.
/// Encoded via ``SiloWireHTTP.encodeSnakeCaseBody`` (convertToSnakeCase).
struct SiloWireHomeDismissal: Encodable, Sendable {
    var progressUpdatedAt: String?
    var seriesId: String?
}
