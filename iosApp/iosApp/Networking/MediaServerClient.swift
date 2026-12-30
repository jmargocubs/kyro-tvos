import Foundation

/// App-owned boundary between Kyro X and a media-server backend.
///
/// Kyro X is a client product. It must not assume there is only one possible
/// server implementation forever. Today's production backend is Silo Server,
/// spoken through ``SiloAPI`` / ``APIv2Client``. Future compatible servers (or
/// test doubles) should conform here so UI and Kyro feature code depend on
/// this protocol rather than on Silo-named types directly.
///
/// ## Current adapter
///
/// ``SiloAPI`` conforms and remains the concrete singleton most call sites
/// still reference. Prefer injecting `any MediaServerClient` (or the shared
/// Silo adapter) at new call sites. Broad method coverage stays on ``SiloAPI``
/// until those surfaces are migrated behind this protocol.
///
/// ## What does *not* belong here
///
/// - Silo wire DTO names (`APIv2*`) — those describe the Silo HTTP contract.
/// - Bonjour service types (`_silo._tcp`, …) — those are LAN discovery for
///   Silo deployments; keep them on the Silo adapter / discovery layer.
/// - Peer-control framing (`SiloControl*`, `SiloFrame`) — Silo LAN protocol.
protocol MediaServerClient: Actor {
    /// Shared v2 HTTP surface for the active backend adapter.
    nonisolated var apiV2Client: APIv2Client { get }

    func currentServerUrl() async -> String
    func currentAccessToken() async -> String?
    func currentProfileId() async -> String?
    func currentUser() async throws -> UserInfo
}

extension SiloAPI: MediaServerClient {}

/// Default production backend: Silo Server via ``SiloAPI``.
enum MediaServerBackends {
    /// The process-wide Silo adapter. UI that is not yet injected should go
    /// through this rather than growing new direct `SiloAPI.shared` call sites
    /// without a migration note.
    static var silo: SiloAPI { .shared }
}
