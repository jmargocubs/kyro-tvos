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
