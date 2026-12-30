import Foundation

/// Silo Server HTTP facade over the Silo REST `/api/v2` contract.
///
/// **Quarantine note:** this type is Silo-adapter machinery, not Kyro product
/// identity. New UI should depend on ``MediaServerClient`` /
/// ``SiloMediaServerAdapter`` (see `SiloAdapter/`). Broad method coverage stays
/// here until call sites finish migrating.
///
/// All HTTP goes through ``HTTPClient/shared``; session state lives in
/// ``TokenStore/shared``. See ``HTTPClient`` for auth header injection and
/// 401 refresh semantics.
actor SiloAPI {
    static let shared = SiloAPI()

    /// Non-private so playback can build media requests on the same transport.
    let http: HTTPClient
    private let tokenStore: TokenStore
    /// The one v2 client for this facade, built from the same injected
    /// transport and token store. `nonisolated` so callers outside the
    /// actor can use `SiloAPI.shared.apiV2Client` without a hop.
    nonisolated let apiV2Client: APIv2Client
    init(
        http: HTTPClient = .shared,
        tokenStore: TokenStore = .shared,
        ownerRecheckBarrier: (@Sendable () async -> Void)? = nil,
        imageSizeCapability: ImageSizeCapability? = nil
    ) {
        self.http = http
        self.tokenStore = tokenStore
        self.apiV2Client = APIv2Client(http: http, tokenStore: tokenStore)
        // Transitional init seams kept so existing tests compile; migrated
        // reads no longer use these facades.
        _ = ownerRecheckBarrier
        _ = imageSizeCapability
    }

    // MARK: - Session state accessors

    func currentServerUrl() async -> String {
        await tokenStore.getServerUrl()
    }

    func currentAccessToken() async -> String? {
        await tokenStore.getAccessToken()
    }

    /// The profile the session is acting as, or nil before one is selected.
    func currentProfileId() async -> String? {
        await tokenStore.getProfileId()
    }

    // Catalog letters/filters/people/search features, ratings, shuffle,
    // trickplay, currentUser, home/image capabilities, artworkQuery,
    // isCurrentOwner, and Home dismissals: MediaServerGate / SiloCatalogTransport

}

// MARK: - Supporting Types

enum APIError: LocalizedError {
    case httpError(statusCode: Int)
    case unsupportedMedia(String)

    var errorDescription: String? {
        switch self {
        case .httpError(let code):
            return "Server returned status \(code)"
        case .unsupportedMedia(let message):
            return message
        }
    }
}
