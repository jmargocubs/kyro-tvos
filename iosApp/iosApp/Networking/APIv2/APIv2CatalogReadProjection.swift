import Foundation

/// Explicit projection into existing presentation models. Numeric IDs remain a
/// legacy consumer boundary: reject unsupported opaque values rather than using
/// zero, dropping versions, or changing the watch transport decoder.
/// Shared with `SiloDomainMapping.itemDetail(from:)` (OpenAPI → Kyro).
func catalogLegacyID(_ value: String) throws -> Int {
    guard let number = Int(value), number > 0, String(number) == value else {
        throw APIv2Error.unsupportedCatalogReadValue
    }
    return number
}

func catalogLegacyInt(_ value: Int64) throws -> Int {
    guard let number = Int(exactly: value) else { throw APIv2Error.unsupportedCatalogReadValue }
    return number
}

// File / track / marker / playback-variant OpenAPI → Kyro mapping lives in
// `SiloAdapter/SiloDomainMapping.swift` (deleted from this projection file).



extension Person {
    init(catalog value: APIv2CatalogRead.Person) throws {
        self.id = value.id
        self.name = value.name
        self.bio = value.bio
        self.birthDate = value.birthDate
        self.deathDate = value.deathDate
        self.birthplace = value.birthplace
        self.photoThumbhash = value.photoThumbhash
        self.tmdbId = value.tmdbId
        self.imdbId = value.imdbId
        self.tvdbId = value.tvdbId
        self.photoUrl = value.photoUrl
    }
}

extension CastMember {
    init(catalog value: APIv2CatalogRead.CastCredit) throws {
        self.name = value.name
        self.character = value.character
        self.order = try catalogLegacyInt(value.order)
        self.personId = value.personId
        self.tmdbId = value.tmdbId
        self.tvdbId = value.tvdbId
        self.imdbId = value.imdbId
        self.photoThumbhash = value.photoThumbhash
        self.photoUrl = value.photoUrl
    }
}

extension CrewMember {
    init(catalog value: APIv2CatalogRead.CrewCredit) {
        self.name = value.name
        self.job = value.job
        self.personId = value.personId
        self.tmdbId = value.tmdbId
        self.tvdbId = value.tvdbId
        self.imdbId = value.imdbId
        self.photoThumbhash = value.photoThumbhash
        self.photoUrl = value.photoUrl
    }
}

extension LeafItemUserData {
    init(catalog value: APIv2CatalogRead.WatchRollup) throws {
        self.played = value.played
        self.isInProgress = value.isInProgress
        self.positionSeconds = value.positionSeconds
        self.durationSeconds = value.durationSeconds
        self.lastFileId = try value.lastFileId.map { try catalogLegacyID($0) }
        self.lastResolution = value.lastResolution
    }
}




extension SubtitleInfoBasic {
    init(catalog value: APIv2CatalogRead.SubtitleInfo) {
        self.source = value.source
        self.language = value.language
        self.codec = value.codec
        self.forced = value.forced
        self.title = value.title
    }
}


extension SubtitleTrackSignature {
    init(catalog value: APIv2CatalogRead.WatchSubtitleSignature) {
        self.source = value.source
        self.language = value.language
        self.codec = value.codec
        self.label = value.label
        self.forced = value.forced
        self.hearingImpaired = value.hearingImpaired
    }
}

extension OverlaySummary {
    init(catalog value: APIv2CatalogRead.CatalogItemOverlay) {
        self.resolution = value.resolution
        self.hdr = value.hdr
        self.audio = value.audio
        self.audioChannels = value.audioChannels
        self.videoCodec = value.videoCodec
        self.container = value.container
        self.aspectRatio = value.aspectRatio
        self.releaseType = value.releaseType
        self.edition = value.edition
        self.multiAudio = value.multiAudio
        self.multiSub = value.multiSub
    }
}

extension AudiobookDetail {
    init(catalog value: APIv2CatalogRead.AudiobookDetailExtension) throws {
        self.authors = value.authors.map { AudiobookPerson(catalog: $0) }
        self.narrators = value.narrators.map { AudiobookPerson(catalog: $0) }
        self.publisher = value.publisher
        self.totalDurationSeconds = try catalogLegacyInt(value.totalDurationSeconds)
        self.series = try value.series.map { try AudiobookSeriesGroup(catalog: $0) }
        self.otherNarrations = try value.otherNarrations.map { try AudiobookNarration(catalog: $0) }
        self.related = try AudiobookRelatedContent(catalog: value.related)
    }
}

extension ItemVideo {
    init(catalog value: APIv2CatalogRead.ItemVideoInfo) {
        self.kind = value.kind
        self.site = value.site
        self.siteKey = value.siteKey
        self.name = value.name
        self.language = value.language
        self.isOfficial = value.isOfficial
    }
}

extension ItemExtra {
    init(catalog value: APIv2CatalogRead.ItemExtraInfo) throws {
        self.contentId = value.contentId
        self.kind = value.kind
        self.title = value.title
        self.durationSeconds = try value.durationSeconds.map { try catalogLegacyInt($0) }
        self.fileId = try value.fileId.map { try catalogLegacyInt($0) }
        self.stillUrl = value.stillUrl
        self.stillThumbhash = value.stillThumbhash
    }
}

extension SeasonUserData {
    init(catalog value: APIv2CatalogRead.WatchRollup) throws {
        self.played = value.played
        self.watchedCount = try catalogLegacyInt(value.watchedCount)
        self.unplayedCount = try catalogLegacyInt(value.unplayedCount)
        self.inProgressCount = try catalogLegacyInt(value.inProgressCount)
    }
}

extension EpisodeFile {
    init(catalog value: APIv2CatalogRead.EpisodeFile) throws {
        self.fileId = try catalogLegacyID(value.fileId)
        self.resolution = value.resolution
        self.codecVideo = value.codecVideo
        self.hdr = value.hdr
        self.audioChannels = try value.audioChannels.map { try catalogLegacyInt($0) }
        self.container = value.container
        self.fileSize = value.fileSize
    }
}





extension AudiobookPerson {
    init(catalog value: APIv2CatalogRead.AudiobookPerson) {
        self.personId = value.personId
        self.name = value.name
        self.photoThumbhash = value.photoThumbhash
        self.photoUrl = value.photoUrl
    }
}

extension AudiobookSeriesGroup {
    init(catalog value: APIv2CatalogRead.AudiobookSeriesGroup) throws {
        self.name = value.name
        self.entries = try value.entries.map { try AudiobookRelatedItem(catalog: $0) }
    }
}

extension AudiobookNarration {
    init(catalog value: APIv2CatalogRead.AudiobookNarration) throws {
        self.contentId = value.contentId
        self.title = value.title
        self.year = try value.year.map { try catalogLegacyInt($0) }
        self.narrators = value.narrators
    }
}

extension AudiobookRelatedContent {
    init(catalog value: APIv2CatalogRead.AudiobookRelatedContent) throws {
        self.alsoByAuthor = try value.alsoByAuthor.map { try AudiobookRelatedItem(catalog: $0) }
        self.similar = try value.similar.map { try AudiobookRelatedItem(catalog: $0) }
    }
}

extension AudiobookRelatedItem {
    init(catalog value: APIv2CatalogRead.AudiobookRelatedItem) throws {
        self.contentId = value.contentId
        self.title = value.title
        self.year = try value.year.map { try catalogLegacyInt($0) }
        self.seriesIndex = try value.seriesIndex.map { try catalogLegacyInt($0) }
        self.posterUrl = value.posterUrl
    }
}

extension Library {
    init(v2 value: APIv2UserLibrary) throws {
        self.init(id: try catalogLegacyID(value.id), name: value.name, type: value.type,
                  sortOrder: value.sortOrder, posterUrl: value.posterUrl)
    }
}

extension ServerTrickplay {
    init(v2 value: APIv2CatalogRead.WatchTrickplay) throws {
        fileId = try catalogLegacyID(value.fileId)
        guard value.intervalMs > 0, value.thumbnailWidth > 0, value.thumbnailHeight > 0,
              value.tileColumns > 0, value.tileRows > 0, value.thumbnailCount > 0 else {
            throw InvalidManifest.geometry
        }
        interval = Double(value.intervalMs) / 1000
        thumbnailWidth = try catalogLegacyInt(value.thumbnailWidth)
        thumbnailHeight = try catalogLegacyInt(value.thumbnailHeight)
        columns = try catalogLegacyInt(value.tileColumns)
        rows = try catalogLegacyInt(value.tileRows)
        count = try catalogLegacyInt(value.thumbnailCount)
        let urls = value.sheets.sorted { $0.index < $1.index }.compactMap { sheet -> URL? in
            guard let url = URL(string: sheet.url),
                  ["http", "https"].contains(url.scheme?.lowercased() ?? "") else { return nil }
            return url
        }
        // A sheet's size in pixels must fit an Int; checked so a bad manifest
        // is refused rather than trapping on overflow.
        let (perSheet, tileOverflow) = columns.multipliedReportingOverflow(by: rows)
        let (_, widthOverflow) = columns.multipliedReportingOverflow(by: thumbnailWidth)
        let (_, heightOverflow) = rows.multipliedReportingOverflow(by: thumbnailHeight)
        guard !tileOverflow, !widthOverflow, !heightOverflow else {
            throw InvalidManifest.geometry
        }
        guard urls.count == value.sheets.count, urls.count == 1 + (count - 1) / perSheet else {
            throw InvalidManifest.sheets
        }
        sheetURLs = urls
        expiresAt = value.expiresAt
    }
}
