import Foundation

// MARK: - Kyro-owned playback file / track models
//
// Shaped from Silo `/api/v2` catalog OpenAPI *behavior* (file versions, tracks,
// markers, playback variants). Owned by Kyro; adapters map OpenAPI wire DTOs
// into these types. Codable field names stay compatible with offline manifests
// that previously stored the transitional Silo-derived structs.

/// Intro / credits / recap (or similar) marker range in seconds.
struct KyroTimeRange: Codable, Hashable, Sendable {
    let start: Double
    let end: Double
}

struct KyroVideoTrack: Codable, Identifiable, Hashable, Sendable {
    let index: Int?
    let codec: String?
    let width: Int?
    let height: Int?
    /// Server emits frame rate as a string (e.g. "23.976").
    let frameRate: String?
    let bitrate: Int?
    let profile: String?
    let level: Int?
    let bitDepth: Int?
    let colorRange: String?
    let colorSpace: String?
    let colorPrimaries: String?
    let colorTransfer: String?
    let videoRange: String?
    let dolbyVision: String?
    let title: String?
    let language: String?
    var id: Int { index ?? 0 }
}

struct KyroAudioTrack: Codable, Identifiable, Hashable, Sendable {
    let index: Int?
    let codec: String?
    let channels: Int?
    /// OpenAPI field `layout`.
    let channelLayout: String?
    let bitrate: Int?
    let sampleRate: Int?
    let language: String?
    let title: String?
    /// Raw stream title as probed, distinct from the cleaned `title`.
    let embeddedTitle: String?
    /// OpenAPI field `default`.
    let isDefault: Bool?
    var id: Int { index ?? 0 }

    enum CodingKeys: String, CodingKey {
        case index
        case codec
        case channels
        case channelLayout = "layout"
        case bitrate
        case sampleRate
        case language
        case title
        case embeddedTitle
        case isDefault = "default"
    }

    init(
        index: Int?,
        codec: String?,
        channels: Int?,
        channelLayout: String?,
        bitrate: Int?,
        sampleRate: Int?,
        language: String?,
        title: String?,
        embeddedTitle: String?,
        isDefault: Bool?
    ) {
        self.index = index
        self.codec = codec
        self.channels = channels
        self.channelLayout = channelLayout
        self.bitrate = bitrate
        self.sampleRate = sampleRate
        self.language = language
        self.title = title
        self.embeddedTitle = embeddedTitle
        self.isDefault = isDefault
    }
}

struct KyroSubtitleTrack: Codable, Identifiable, Hashable, Sendable {
    /// Optional: OpenAPI `index,omitempty` — stream 0 or external sidecars may omit it.
    let index: Int?
    let codec: String?
    let language: String?
    let title: String?
    let embeddedTitle: String?
    let forced: Bool?
    let hearingImpaired: Bool?
    let isDefault: Bool?
    let external: Bool?
    let externalPath: String?
    var id: String { "\(index ?? -1)|\(externalPath ?? "")" }

    /// FFmpeg stream index used by the detail selector and player.
    /// Embedded tracks with a missing index mean 0; external sidecars stay nil.
    var selectionIndex: Int? {
        if let index { return index }
        return external == true ? nil : 0
    }

    enum CodingKeys: String, CodingKey {
        case index
        case codec
        case language
        case title
        case embeddedTitle
        case forced
        case hearingImpaired
        case isDefault = "default"
        case external
        case externalPath = "fileName"
    }

    init(
        index: Int?,
        codec: String?,
        language: String?,
        title: String?,
        embeddedTitle: String?,
        forced: Bool?,
        hearingImpaired: Bool?,
        isDefault: Bool?,
        external: Bool?,
        externalPath: String?
    ) {
        self.index = index
        self.codec = codec
        self.language = language
        self.title = title
        self.embeddedTitle = embeddedTitle
        self.forced = forced
        self.hearingImpaired = hearingImpaired
        self.isDefault = isDefault
        self.external = external
        self.externalPath = externalPath
    }
}

struct KyroVersionChapter: Codable, Hashable, Sendable {
    let index: Int
    let title: String?
    let startSeconds: Double
    let endSeconds: Double?
    let source: String?
    let thumbnailUrl: String?
    let thumbnailThumbhash: String?
}

/// One playable file / edition for a catalog item or watch document.
struct KyroFileVersion: Codable, Identifiable, Hashable, Sendable {
    let fileId: Int
    let fileName: String?
    let resolution: String?
    let codecVideo: String?
    let codecAudio: String?
    let hdr: Bool?
    let container: String?
    let fileSize: Int64?
    let duration: Double?
    let bitrate: Int?
    let videoTracks: [KyroVideoTrack]?
    let audioTracks: [KyroAudioTrack]?
    let subtitleTracks: [KyroSubtitleTrack]?
    let chapters: [KyroVersionChapter]?
    let intro: KyroTimeRange?
    let credits: KyroTimeRange?
    let recap: KyroTimeRange?
    let presentationKind: String?
    let presentationGroupKey: String?
    let presentationPartIndex: Int?
    let presentationPartTotal: Int?
    /// Display label for the edition; `editionKey` is the stable grouping key.
    let editionRaw: String?
    let editionKey: String?
    /// Server-resolved default audio ordinal; mutable so settlement can fold
    /// in a pick the server has not stored yet.
    var effectiveAudioTrackIndex: Int?
    var effectiveAudioLanguage: String?
    /// Whether the server publishes seek-bar previews for this file.
    let trickplayAvailable: Bool?
    var id: Int { fileId }
    var editionDisplayLabel: String {
        let trimmed = editionRaw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Standard" : trimmed
    }

    init(
        fileId: Int,
        fileName: String?,
        resolution: String?,
        codecVideo: String?,
        codecAudio: String?,
        hdr: Bool?,
        container: String?,
        fileSize: Int64?,
        duration: Double?,
        bitrate: Int?,
        videoTracks: [KyroVideoTrack]?,
        audioTracks: [KyroAudioTrack]?,
        subtitleTracks: [KyroSubtitleTrack]?,
        chapters: [KyroVersionChapter]?,
        intro: KyroTimeRange? = nil,
        credits: KyroTimeRange? = nil,
        recap: KyroTimeRange? = nil,
        presentationKind: String? = nil,
        presentationGroupKey: String? = nil,
        presentationPartIndex: Int? = nil,
        presentationPartTotal: Int? = nil,
        editionRaw: String? = nil,
        editionKey: String? = nil,
        effectiveAudioTrackIndex: Int? = nil,
        effectiveAudioLanguage: String? = nil,
        trickplayAvailable: Bool? = nil
    ) {
        self.fileId = fileId
        self.fileName = fileName
        self.resolution = resolution
        self.codecVideo = codecVideo
        self.codecAudio = codecAudio
        self.hdr = hdr
        self.container = container
        self.fileSize = fileSize
        self.duration = duration
        self.bitrate = bitrate
        self.videoTracks = videoTracks
        self.audioTracks = audioTracks
        self.subtitleTracks = subtitleTracks
        self.chapters = chapters
        self.intro = intro
        self.credits = credits
        self.recap = recap
        self.presentationKind = presentationKind
        self.presentationGroupKey = presentationGroupKey
        self.presentationPartIndex = presentationPartIndex
        self.presentationPartTotal = presentationPartTotal
        self.editionRaw = editionRaw
        self.editionKey = editionKey
        self.effectiveAudioTrackIndex = effectiveAudioTrackIndex
        self.effectiveAudioLanguage = effectiveAudioLanguage
        self.trickplayAvailable = trickplayAvailable
    }
}

struct KyroPlaybackVariant: Codable, Hashable, Sendable {
    let variantId: String
    let editionRaw: String?
    let editionKey: String?
    let presentationKind: String?
    let presentationGroupKey: String?
    let partCount: Int
    let totalDuration: Double?
    let defaultFileId: Int?
    let parts: [KyroPlaybackVariantPart]
}

struct KyroPlaybackVariantPart: Codable, Hashable, Sendable {
    let partIndex: Int
    let defaultFileId: Int?
    let totalDuration: Double?
    let versions: [KyroFileVersion]
}
