import Foundation

/// App-owned boundary between Kyro X and a media-server backend.
///
/// Kyro X is a client product. UI and Kyro feature code should depend on this
/// protocol (and on ``KyroMediaItem`` / related domain types) rather than on
/// Silo-named types directly. Today's production backend is Silo Server,
/// spoken through ``SiloMediaServerAdapter`` → ``SiloAPI`` / ``APIv2Client``.
///
/// ## Migration note
///
/// Many call sites still reference ``SiloAPI.shared`` directly. Prefer
/// ``MediaServerSession/shared`` / ``any MediaServerClient`` at new and
/// touched call sites. Broad method coverage remains on ``SiloAPI`` until
/// those surfaces move behind this protocol.
///
/// ## What does *not* belong here
///
/// - Silo wire DTO names (`APIv2*`) — Silo HTTP contract.
/// - Bonjour service types (`_silo._tcp`, …) — Silo LAN discovery.
/// - Peer-control framing (`SiloControl*`, `SiloFrame`) — Silo LAN protocol.
protocol MediaServerClient: Actor {
    var serverKind: MediaServerKind { get }
    var capabilities: MediaServerCapabilities { get }

    func currentServerURL() async -> String
    func currentAccessToken() async -> String?
    func currentProfileID() async -> String?
    func currentAuthSession() async throws -> KyroAuthSession

    func homeRows() async throws -> [KyroHomeRow]
    func libraries() async throws -> [KyroLibrary]
    func item(id: KyroItemID) async throws -> KyroMediaItem
    func search(query: String) async throws -> [KyroMediaItem]
    func preparePlayback(_ request: KyroPlaybackRequest) async throws -> KyroPlaybackSession
}

/// Process-wide active backend. UI that is not yet injected should go through
/// this rather than growing new direct `SiloAPI.shared` call sites without a
/// migration note.
@MainActor
enum MediaServerSession {
    /// The live adapter for the active saved server.
    private(set) static var client: any MediaServerClient = SiloMediaServerAdapter.shared

    /// Capabilities of the active client (Silo today).
    static var capabilities: MediaServerCapabilities {
        get async { await client.capabilities }
    }

    static var kind: MediaServerKind {
        get async { await client.serverKind }
    }

    /// Point the session at a different backend. Stub kinds throw on use.
    static func activate(kind: MediaServerKind) {
        switch kind {
        case .silo:
            client = SiloMediaServerAdapter.shared
        case .jellyfin:
            client = UnsupportedMediaServerClient(kind: .jellyfin)
        case .plex:
            client = UnsupportedMediaServerClient(kind: .plex)
        case .emby:
            client = UnsupportedMediaServerClient(kind: .emby)
        }
    }

    /// Default production backend: Silo Server.
    static var silo: SiloAPI { .shared }
}

/// Placeholder client for server kinds without an adapter yet.
actor UnsupportedMediaServerClient: MediaServerClient {
    let serverKind: MediaServerKind
    let capabilities: MediaServerCapabilities

    init(kind: MediaServerKind) {
        self.serverKind = kind
        self.capabilities = .capabilities(for: kind)
    }

    func currentServerURL() async -> String { "" }
    func currentAccessToken() async -> String? { nil }
    func currentProfileID() async -> String? { nil }

    func currentAuthSession() async throws -> KyroAuthSession {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func homeRows() async throws -> [KyroHomeRow] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func libraries() async throws -> [KyroLibrary] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func item(id: KyroItemID) async throws -> KyroMediaItem {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func search(query: String) async throws -> [KyroMediaItem] {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }

    func preparePlayback(_ request: KyroPlaybackRequest) async throws -> KyroPlaybackSession {
        throw MediaServerClientError.unsupportedServer(serverKind)
    }
}
