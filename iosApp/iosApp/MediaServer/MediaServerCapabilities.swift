import Foundation

/// Feature flags for the active media-server adapter.
///
/// UI that depends on Silo-only surfaces (Live TV guide depth, Watch Party,
/// Silo AI subtitles, Rooms, etc.) must consult these flags so a future
/// Jellyfin/Plex adapter can hide or disable those controls cleanly.
struct MediaServerCapabilities: Sendable, Equatable, Hashable {
    var libraries: Bool
    var search: Bool
    var playback: Bool
    var progressSync: Bool
    var downloads: Bool
    var liveTV: Bool
    var watchParty: Bool
    var collections: Bool
    var requests: Bool
    var aiSubtitles: Bool
    var themeMusic: Bool
    var deviceLogin: Bool
    var serverBranding: Bool
    var peerRemoteControl: Bool

    static let none = MediaServerCapabilities(
        libraries: false,
        search: false,
        playback: false,
        progressSync: false,
        downloads: false,
        liveTV: false,
        watchParty: false,
        collections: false,
        requests: false,
        aiSubtitles: false,
        themeMusic: false,
        deviceLogin: false,
        serverBranding: false,
        peerRemoteControl: false
    )

    /// Full Silo Server surface as Kyro X uses it today.
    static let silo = MediaServerCapabilities(
        libraries: true,
        search: true,
        playback: true,
        progressSync: true,
        downloads: true,
        liveTV: true,
        watchParty: true,
        collections: true,
        requests: true,
        aiSubtitles: true,
        themeMusic: true,
        deviceLogin: true,
        serverBranding: true,
        peerRemoteControl: true
    )

    /// Conservative defaults for stubbed future adapters.
    static let stubUnsupported = MediaServerCapabilities.none

    static func capabilities(for kind: MediaServerKind) -> MediaServerCapabilities {
        switch kind {
        case .silo: return .silo
        case .jellyfin, .plex, .emby: return .stubUnsupported
        }
    }
}
