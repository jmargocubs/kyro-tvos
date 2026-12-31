import Foundation

// MARK: - Kyro-owned detail nest models
//
// Shaped from Silo `/api/v2` catalog OpenAPI *behavior* (watch rollups,
// episode file summaries, cast/crew credits, subtitle info). Owned by Kyro;
// adapters map OpenAPI wire DTOs into these types. Codable field names stay
// compatible with offline / cache payloads that previously stored the
// transitional Silo-derived structs.

/// Season-level watch rollup (watched / unplayed / in-progress counts).
struct KyroSeasonUserData: Codable, Hashable, Sendable {
    let played: Bool
    let watchedCount: Int?
    let unplayedCount: Int?
    let inProgressCount: Int?

    init(
        played: Bool = false,
        watchedCount: Int? = nil,
        unplayedCount: Int? = nil,
        inProgressCount: Int? = nil
    ) {
        self.played = played
        self.watchedCount = watchedCount
        self.unplayedCount = unplayedCount
        self.inProgressCount = inProgressCount
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        played = try c.decodeIfPresent(Bool.self, forKey: .played) ?? false
        watchedCount = try c.decodeIfPresent(Int.self, forKey: .watchedCount)
        unplayedCount = try c.decodeIfPresent(Int.self, forKey: .unplayedCount)
        inProgressCount = try c.decodeIfPresent(Int.self, forKey: .inProgressCount)
    }
}

/// Leaf item (movie / episode / audiobook) playback progress rollup.
struct KyroLeafItemUserData: Codable, Hashable, Sendable {
    let played: Bool
    let isInProgress: Bool?
    let positionSeconds: Double?
    let durationSeconds: Double?
    let lastFileId: Int?
    let lastResolution: String?

    init(
        played: Bool = false,
        isInProgress: Bool? = nil,
        positionSeconds: Double? = nil,
        durationSeconds: Double? = nil,
        lastFileId: Int? = nil,
        lastResolution: String? = nil
    ) {
        self.played = played
        self.isInProgress = isInProgress
        self.positionSeconds = positionSeconds
        self.durationSeconds = durationSeconds
        self.lastFileId = lastFileId
        self.lastResolution = lastResolution
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        played = try c.decodeIfPresent(Bool.self, forKey: .played) ?? false
        isInProgress = try c.decodeIfPresent(Bool.self, forKey: .isInProgress)
        positionSeconds = try c.decodeIfPresent(Double.self, forKey: .positionSeconds)
        durationSeconds = try c.decodeIfPresent(Double.self, forKey: .durationSeconds)
        lastFileId = try c.decodeIfPresent(Int.self, forKey: .lastFileId)
        lastResolution = try c.decodeIfPresent(String.self, forKey: .lastResolution)
    }
}

/// Compact file summary on an episode list row (not a full `KyroFileVersion`).
struct KyroEpisodeFile: Codable, Hashable, Sendable {
    let fileId: Int
    let resolution: String?
    let codecVideo: String?
    let hdr: Bool?
    let audioChannels: Int?
    let container: String?
    let fileSize: Int64?
}

/// Lightweight subtitle stream descriptor on detail / watch documents.
struct KyroSubtitleInfoBasic: Codable, Hashable, Sendable {
    let source: String?
    let language: String?
    let codec: String?
    let forced: Bool?
    let title: String?
}

/// Cast credit on a title detail page.
struct KyroCastMember: Codable, Identifiable, Hashable, Sendable {
    let name: String
    let character: String?
    let order: Int?
    let personId: String?
    let tmdbId: String?
    let tvdbId: String?
    let imdbId: String?
    var photoUrl: String?
    let photoThumbhash: String?

    var id: String { personId ?? "\(name)-\(character ?? "")" }

    init(
        name: String,
        character: String? = nil,
        order: Int? = nil,
        personId: String? = nil,
        tmdbId: String? = nil,
        tvdbId: String? = nil,
        imdbId: String? = nil,
        photoUrl: String? = nil,
        photoThumbhash: String? = nil
    ) {
        self.name = name
        self.character = character
        self.order = order
        self.personId = personId
        self.tmdbId = tmdbId
        self.tvdbId = tvdbId
        self.imdbId = imdbId
        self.photoUrl = photoUrl
        self.photoThumbhash = photoThumbhash
    }
}

/// Crew credit on a title detail page.
struct KyroCrewMember: Codable, Identifiable, Hashable, Sendable {
    let name: String
    let job: String?
    let personId: String?
    let tmdbId: String?
    let tvdbId: String?
    let imdbId: String?
    var photoUrl: String?
    let photoThumbhash: String?

    var id: String { "\(personId ?? name)-\(job ?? "")" }

    init(
        name: String,
        job: String? = nil,
        personId: String? = nil,
        tmdbId: String? = nil,
        tvdbId: String? = nil,
        imdbId: String? = nil,
        photoUrl: String? = nil,
        photoThumbhash: String? = nil
    ) {
        self.name = name
        self.job = job
        self.personId = personId
        self.tmdbId = tmdbId
        self.tvdbId = tvdbId
        self.imdbId = imdbId
        self.photoUrl = photoUrl
        self.photoThumbhash = photoThumbhash
    }
}

// MARK: - Person / trailer / audiobook / subtitle-signature nests

/// Person profile document (search hit or person detail page).
struct KyroPerson: Identifiable, Hashable, Sendable, Codable {
    let id: String
    let name: String
    let bio: String?
    let birthDate: String?
    let deathDate: String?
    let birthplace: String?
    var photoUrl: String?
    let photoThumbhash: String?
    let tmdbId: String?
    let imdbId: String?
    let tvdbId: String?

    init(
        id: String,
        name: String,
        bio: String? = nil,
        birthDate: String? = nil,
        deathDate: String? = nil,
        birthplace: String? = nil,
        photoUrl: String? = nil,
        photoThumbhash: String? = nil,
        tmdbId: String? = nil,
        imdbId: String? = nil,
        tvdbId: String? = nil
    ) {
        self.id = id
        self.name = name
        self.bio = bio
        self.birthDate = birthDate
        self.deathDate = deathDate
        self.birthplace = birthplace
        self.photoUrl = photoUrl
        self.photoThumbhash = photoThumbhash
        self.tmdbId = tmdbId
        self.imdbId = imdbId
        self.tvdbId = tvdbId
    }
}

/// Remote provider video reference on a title (YouTube trailer, etc.).
struct KyroItemVideo: Codable, Hashable, Sendable {
    let kind: String
    let site: String
    let siteKey: String
    let name: String?
    let language: String?
    let isOfficial: Bool

    init(
        kind: String,
        site: String,
        siteKey: String,
        name: String? = nil,
        language: String? = nil,
        isOfficial: Bool = false
    ) {
        self.kind = kind
        self.site = site
        self.siteKey = siteKey
        self.name = name
        self.language = language
        self.isOfficial = isOfficial
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = try c.decode(String.self, forKey: .kind)
        site = try c.decode(String.self, forKey: .site)
        siteKey = try c.decode(String.self, forKey: .siteKey)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        language = try c.decodeIfPresent(String.self, forKey: .language)
        isOfficial = try c.decodeIfPresent(Bool.self, forKey: .isOfficial) ?? false
    }
}

/// Local extras file playable from a title detail page.
struct KyroItemExtra: Codable, Hashable, Identifiable, Sendable {
    let contentId: String
    let kind: String
    let title: String?
    let durationSeconds: Int?
    let fileId: Int?
    var stillUrl: String?
    var stillThumbhash: String?
    var id: String { contentId }

    init(
        contentId: String,
        kind: String,
        title: String? = nil,
        durationSeconds: Int? = nil,
        fileId: Int? = nil,
        stillUrl: String? = nil,
        stillThumbhash: String? = nil
    ) {
        self.contentId = contentId
        self.kind = kind
        self.title = title
        self.durationSeconds = durationSeconds
        self.fileId = fileId
        self.stillUrl = stillUrl
        self.stillThumbhash = stillThumbhash
    }
}

/// Relocate the same subtitle track across episodes when stream indexes shift.
struct KyroSubtitleTrackSignature: Codable, Hashable, Sendable {
    let source: String?
    let language: String?
    let codec: String?
    let label: String?
    let forced: Bool
    let hearingImpaired: Bool

    init(
        source: String? = nil,
        language: String? = nil,
        codec: String? = nil,
        label: String? = nil,
        forced: Bool = false,
        hearingImpaired: Bool = false
    ) {
        self.source = source
        self.language = language
        self.codec = codec
        self.label = label
        self.forced = forced
        self.hearingImpaired = hearingImpaired
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        source = try c.decodeIfPresent(String.self, forKey: .source)
        language = try c.decodeIfPresent(String.self, forKey: .language)
        codec = try c.decodeIfPresent(String.self, forKey: .codec)
        label = try c.decodeIfPresent(String.self, forKey: .label)
        forced = try c.decodeIfPresent(Bool.self, forKey: .forced) ?? false
        hearingImpaired = try c.decodeIfPresent(Bool.self, forKey: .hearingImpaired) ?? false
    }
}

/// Audio counterpart to `KyroSubtitleTrackSignature`. Layout + channels let
/// the server prefer "5.1 English Atmos" over "stereo English commentary"
/// across episodes. Wire key `default` (not `is_default`) matches OpenAPI
/// audio-pref track signatures.
struct KyroAudioTrackSignature: Encodable, Hashable, Sendable {
    let language: String?
    let title: String?
    let embeddedTitle: String?
    let codec: String?
    let layout: String?
    let channels: Int?
    let isDefault: Bool

    init(
        language: String? = nil,
        title: String? = nil,
        embeddedTitle: String? = nil,
        codec: String? = nil,
        layout: String? = nil,
        channels: Int? = nil,
        isDefault: Bool = false
    ) {
        self.language = language
        self.title = title
        self.embeddedTitle = embeddedTitle
        self.codec = codec
        self.layout = layout
        self.channels = channels
        self.isDefault = isDefault
    }

    enum CodingKeys: String, CodingKey {
        case language, title
        case embeddedTitle = "embedded_title"
        case codec, layout, channels
        case isDefault = "default"
    }
}

/// Audiobook-specific extension on a catalog detail document.
struct KyroAudiobookDetail: Codable, Hashable, Sendable {
    let authors: [KyroAudiobookPerson]
    let narrators: [KyroAudiobookPerson]
    let publisher: String?
    let totalDurationSeconds: Int?
    let series: KyroAudiobookSeriesGroup?
    let otherNarrations: [KyroAudiobookNarration]
    let related: KyroAudiobookRelatedContent?

    init(
        authors: [KyroAudiobookPerson] = [],
        narrators: [KyroAudiobookPerson] = [],
        publisher: String? = nil,
        totalDurationSeconds: Int? = nil,
        series: KyroAudiobookSeriesGroup? = nil,
        otherNarrations: [KyroAudiobookNarration] = [],
        related: KyroAudiobookRelatedContent? = nil
    ) {
        self.authors = authors
        self.narrators = narrators
        self.publisher = publisher
        self.totalDurationSeconds = totalDurationSeconds
        self.series = series
        self.otherNarrations = otherNarrations
        self.related = related
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        authors = try c.decodeIfPresent([KyroAudiobookPerson].self, forKey: .authors) ?? []
        narrators = try c.decodeIfPresent([KyroAudiobookPerson].self, forKey: .narrators) ?? []
        publisher = try c.decodeIfPresent(String.self, forKey: .publisher)
        totalDurationSeconds = try c.decodeIfPresent(Int.self, forKey: .totalDurationSeconds)
        series = try c.decodeIfPresent(KyroAudiobookSeriesGroup.self, forKey: .series)
        otherNarrations = try c.decodeIfPresent([KyroAudiobookNarration].self, forKey: .otherNarrations) ?? []
        related = try c.decodeIfPresent(KyroAudiobookRelatedContent.self, forKey: .related)
    }
}

struct KyroAudiobookPerson: Codable, Identifiable, Hashable, Sendable {
    let personId: String?
    let name: String
    var photoUrl: String?
    let photoThumbhash: String?
    var id: String { personId ?? name }

    init(
        personId: String? = nil,
        name: String,
        photoUrl: String? = nil,
        photoThumbhash: String? = nil
    ) {
        self.personId = personId
        self.name = name
        self.photoUrl = photoUrl
        self.photoThumbhash = photoThumbhash
    }
}

struct KyroAudiobookSeriesGroup: Codable, Hashable, Sendable {
    let name: String?
    let entries: [KyroAudiobookRelatedItem]

    init(name: String? = nil, entries: [KyroAudiobookRelatedItem] = []) {
        self.name = name
        self.entries = entries
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        entries = try c.decodeIfPresent([KyroAudiobookRelatedItem].self, forKey: .entries) ?? []
    }
}

struct KyroAudiobookRelatedContent: Codable, Hashable, Sendable {
    let alsoByAuthor: [KyroAudiobookRelatedItem]
    let similar: [KyroAudiobookRelatedItem]

    init(
        alsoByAuthor: [KyroAudiobookRelatedItem] = [],
        similar: [KyroAudiobookRelatedItem] = []
    ) {
        self.alsoByAuthor = alsoByAuthor
        self.similar = similar
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        alsoByAuthor = try c.decodeIfPresent([KyroAudiobookRelatedItem].self, forKey: .alsoByAuthor) ?? []
        similar = try c.decodeIfPresent([KyroAudiobookRelatedItem].self, forKey: .similar) ?? []
    }
}

struct KyroAudiobookRelatedItem: Codable, Identifiable, Hashable, Sendable {
    let contentId: String
    let title: String
    let year: Int?
    var posterUrl: String?
    let seriesIndex: Int?
    var id: String { contentId }

    init(
        contentId: String,
        title: String,
        year: Int? = nil,
        posterUrl: String? = nil,
        seriesIndex: Int? = nil
    ) {
        self.contentId = contentId
        self.title = title
        self.year = year
        self.posterUrl = posterUrl
        self.seriesIndex = seriesIndex
    }
}

struct KyroAudiobookNarration: Codable, Identifiable, Hashable, Sendable {
    let contentId: String
    let title: String
    let year: Int?
    let narrators: [String]
    var id: String { contentId }

    init(
        contentId: String,
        title: String,
        year: Int? = nil,
        narrators: [String] = []
    ) {
        self.contentId = contentId
        self.title = title
        self.year = year
        self.narrators = narrators
    }
}
