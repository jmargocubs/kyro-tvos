import Foundation

/// Thin test facade for Round 12 clean-room settings (replaces deleted Silo settings facade).
@MainActor
struct CleanRoomSettingsTestAPI {
    func getContractCapabilities(
        requestIdentity: HTTPRequestIdentity? = nil
    ) async -> SettingsCapabilitiesResult {
        await MediaServerGate.getContractCapabilities(requestIdentity: requestIdentity)
    }

    func overlayConfig(requestIdentity: HTTPRequestIdentity? = nil) async throws -> APIv2OverlayConfig {
        try await MediaServerGate.overlayConfig(requestIdentity: requestIdentity)
    }

    func getEffectiveValues(
        keys: [SettingKey] = [],
        libraryIds: [Int] = [],
        seriesIds: [String] = [],
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> EffectiveSettingValuesResponse {
        try await MediaServerGate.getEffectiveValues(
            keys: keys,
            libraryIds: libraryIds,
            seriesIds: seriesIds,
            requestIdentity: requestIdentity
        )
    }

    @discardableResult
    func putValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        value: SettingJSONValue,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> StoredSettingValue {
        try await MediaServerGate.putValue(
            key: key,
            scope: scope,
            value: value,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }

    @discardableResult
    func putNavigationShortcutItem(
        _ item: PrimaryMenuItem,
        present: Bool,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws -> StoredSettingValue {
        try await MediaServerGate.putNavigationShortcutItem(
            item,
            present: present,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }

    func deleteValue(
        key: SettingKey,
        scope: SettingScopeIdentity,
        profileId: String? = nil,
        requestIdentity: HTTPRequestIdentity? = nil
    ) async throws {
        try await MediaServerGate.deleteValue(
            key: key,
            scope: scope,
            profileId: profileId,
            requestIdentity: requestIdentity
        )
    }
}
