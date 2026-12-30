import Foundation

/// Which media-server product a saved connection talks to.
///
/// Kyro X is a multi-server client. Today only ``silo`` is implemented.
/// Other cases exist so onboarding/settings can model a second backend
/// without rewriting call sites when an adapter lands.
enum MediaServerKind: String, Codable, CaseIterable, Identifiable, Sendable, Hashable {
    case silo
    case jellyfin
    case plex
    case emby

    var id: String { rawValue }

    /// User-facing product name for this server kind (not Kyro's own brand).
    var displayName: String {
        switch self {
        case .silo: return "Silo"
        case .jellyfin: return "Jellyfin"
        case .plex: return "Plex"
        case .emby: return "Emby"
        }
    }

    /// True when Kyro ships a working adapter for this kind.
    var isSupported: Bool {
        switch self {
        case .silo: return true
        case .jellyfin, .plex, .emby: return false
        }
    }

    /// Short copy for pickers when the kind is not yet wired.
    var unsupportedMessage: String {
        "\(displayName) is not supported in this version of \(AppBrand.name) yet."
    }
}
