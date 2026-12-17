#if KYRO_STANDALONE_TESTS
import Foundation

@main
enum TVCloudRestoreFoundationHostChecks {
    private static let generation = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
    private static let writerA = UUID(uuidString: "00000000-0000-4000-8000-000000000011")!
    private static let writerB = UUID(uuidString: "00000000-0000-4000-8000-000000000012")!
    private static let station = UUID(uuidString: "00000000-0000-4000-8000-000000000021")!
    private static let server = "00000000-0000-4000-8000-000000000031"
    private static let account = "00000000-0000-4000-8000-000000000041"
    private static let profile = "00000000-0000-4000-8000-000000000051"

    private static let productScope = TVCloudSyncContract.Scope.product
    private static let profileScope = TVCloudSyncContract.Scope.profile(
        serverPrincipal: server,
        account: account,
        profile: profile
    )

    static func main() throws {
        gateRejectsUnavailableOrUntrustedRestore()
        try wireSchemaRoundTripsAndUsesStableOrdering()
        try mergeEnforcesDeletionAndConflictRules()
        try codecsAreBoundedAndRejectUnknownKeys()
        epochAndProgressUseRealState()
        print("TV cloud restore/contract foundation: 32 assertions passed")
    }

    private static func gateRejectsUnavailableOrUntrustedRestore() {
        check(gate(cloud: false, consent: true, local: productScope, remote: productScope) == .localOnly)
        check(gate(cloud: true, consent: false, local: productScope, remote: productScope) == .consentRequired)
        check(gate(cloud: true, consent: true, local: nil, remote: productScope) == .identityUnavailable)
        check(gate(cloud: true, consent: true, local: profileScope, remote: productScope) == .accountMismatch)
        check(gate(cloud: true, consent: true, local: profileScope, remote: profileScope) == .allowed)

        let invalidScope = TVCloudSyncContract.Scope.profile(
            serverPrincipal: "https://private.example.invalid",
            account: account,
            profile: profile
        )
        check(gate(cloud: true, consent: true, local: invalidScope, remote: invalidScope) == .identityUnavailable)
    }

    private static func wireSchemaRoundTripsAndUsesStableOrdering() throws {
        let productRecord = record(scope: productScope, key: .radioBrowserFavorite(stationUUID: station),
                                  value: .membership(true), revision: 1, writer: writerA)
        let profileRecord = record(scope: profileScope, key: .radioBrowserFavorite(stationUUID: station),
                                   value: .membership(true), revision: 1, writer: writerB)
        let firstOrder = try TVCloudSyncContract.encode([productRecord, profileRecord])
        let reverseOrder = try TVCloudSyncContract.encode([profileRecord, productRecord])
        check(firstOrder == reverseOrder)
        let decoded = try TVCloudSyncContract.decode(firstOrder)
        check(decoded.count == 2)

        let goldenJSON = #"[{"schemaVersion":2,"namespaceGeneration":"11111111-2222-4333-8444-555555555555","scope":{"kind":"product"},"key":"radio.favorite.browser/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee","value":{"kind":"membership","boolean":true},"revision":1,"writerID":"66666666-7777-4888-8999-aaaaaaaaaaaa"}]"#
        let goldenRecords = try TVCloudSyncContract.decode(Data(goldenJSON.utf8))
        check(goldenRecords.first?.key.wireValue == "radio.favorite.browser/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee")

        let json = try JSONSerialization.jsonObject(with: firstOrder) as! [[String: Any]]
        let sample = json.first!
        let scope = sample["scope"] as! [String: Any]
        let value = sample["value"] as! [String: Any]
        check(sample["schemaVersion"] as? Int == 2)
        check(sample["namespaceGeneration"] as? String == generation.uuidString)
        check((sample["key"] as? String)?.hasPrefix("radio.favorite.browser/") == true)
        check((scope["kind"] as? String) == "product" || (scope["kind"] as? String) == "profile")
        check(value["kind"] as? String == "membership" && value["boolean"] as? Bool == true)
        check((sample["revision"] as? Int) == 1 && sample["writerID"] != nil)
        check(sample["observedRevision"] == nil || sample["observedRevision"] is NSNull)
    }

    private static func mergeEnforcesDeletionAndConflictRules() throws {
        let key = TVCloudSyncContract.Key.radioBrowserFavorite(stationUUID: station)
        let staleFavorite = record(scope: productScope, key: key, value: .membership(true),
                                   revision: 5, writer: writerA)
        let deletion = record(scope: productScope, key: key, value: .membership(false),
                              revision: 5, writer: writerB)
        let tombstoneWinner = try TVCloudSyncContract.merge([staleFavorite], [deletion])
        check(tombstoneWinner.first?.value == .membership(false))

        let invalidReadd = record(scope: productScope, key: key, value: .membership(true),
                                  revision: 6, writer: writerA)
        check(throwsError(.staleAddition) {
            _ = try TVCloudSyncContract.merge([deletion], [invalidReadd])
        })
        let staleBaseline = record(scope: productScope, key: key, value: .membership(true),
                                   revision: 7, observedRevision: 4, writer: writerA)
        check(throwsError(.staleAddition) {
            _ = try TVCloudSyncContract.merge([deletion], [staleBaseline])
        })
        let intentionalReadd = record(scope: productScope, key: key, value: .membership(true),
                                      revision: 6, observedRevision: 5, writer: writerA)
        let readdWinner = try TVCloudSyncContract.merge([deletion], [intentionalReadd])
        check(readdWinner.first?.value == .membership(true))

        let gridTrue = record(scope: productScope, key: .radioLibraryGrid, value: .boolean(true),
                              revision: 2, writer: writerA)
        let gridFalse = record(scope: productScope, key: .radioLibraryGrid, value: .boolean(false),
                               revision: 2, writer: writerB)
        check(throwsError(.conflictingPayload) { _ = try TVCloudSyncContract.merge([gridTrue], [gridFalse]) })

        let otherGeneration = record(generation: UUID(uuidString: "00000000-0000-4000-8000-000000000099")!,
                                     scope: productScope, key: .radioLibraryGrid, value: .boolean(true),
                                     revision: 1, writer: writerA)
        check(throwsError(.namespaceMismatch) { _ = try TVCloudSyncContract.merge([gridTrue], [otherGeneration]) })
    }

    private static func codecsAreBoundedAndRejectUnknownKeys() throws {
        let valid = record(scope: productScope, key: .radioLibraryGrid, value: .boolean(true),
                           revision: 1, writer: writerA)
        check(throwsError(.tooManyRecords) {
            _ = try TVCloudSyncContract.merge(Array(repeating: valid, count: TVCloudSyncContract.maximumRecordCount + 1), [])
        })
        check(throwsError(.tooLarge) {
            _ = try TVCloudSyncContract.decode(Data(repeating: 0x20, count: TVCloudSyncContract.maximumEncodedBytes + 1))
        })
        let unknownKeyJSON = Data(#"[{"schemaVersion":2,"namespaceGeneration":"00000000-0000-4000-8000-000000000001","scope":{"kind":"product"},"key":"liveTV.provider.secret","value":{"kind":"boolean","boolean":true},"revision":1,"writerID":"00000000-0000-4000-8000-000000000011"}]"#.utf8)
        check(throwsAnyError { _ = try TVCloudSyncContract.decode(unknownKeyJSON) })
        check(throwsError(.invalidRecord) {
            try record(scope: productScope, key: .radioLibraryGrid, value: .membership(true),
                       revision: 1, writer: writerA).validate()
        })
    }

    private static func epochAndProgressUseRealState() {
        let accountEpoch = UUID(uuidString: account)!
        let epoch = TVCloudSyncContract.OperationEpoch(account: accountEpoch, consent: 7)
        check(epoch.isCurrent(account: accountEpoch, consent: 7))
        check(!epoch.isCurrent(account: accountEpoch, consent: 8))
        check(!epoch.isCurrent(account: writerA, consent: 7))

        let unknown = TVCloudSyncContract.RestoreProgress(stage: .reading, completedRecords: 2, totalRecords: nil)
        check(unknown.isValid && unknown.fraction == nil)
        let counted = TVCloudSyncContract.RestoreProgress(stage: .applying, completedRecords: 3, totalRecords: 8)
        check(counted.fraction == 0.375)
        let impossible = TVCloudSyncContract.RestoreProgress(stage: .applying, completedRecords: 9, totalRecords: 8)
        check(!impossible.isValid && impossible.fraction == nil)
    }

    private static func gate(
        cloud: Bool,
        consent: Bool,
        local: TVCloudSyncContract.Scope?,
        remote: TVCloudSyncContract.Scope?
    ) -> TVCloudRestoreGate {
        TVCloudSyncContract.restoreGate(
            cloudAccountAvailable: cloud,
            consented: consent,
            activeScope: local,
            recordScope: remote
        )
    }

    private static func record(
        generation: UUID = generation,
        scope: TVCloudSyncContract.Scope,
        key: TVCloudSyncContract.Key,
        value: TVCloudSyncContract.Value,
        revision: UInt64,
        observedRevision: UInt64? = nil,
        writer: UUID
    ) -> TVCloudSyncContract.Record {
        TVCloudSyncContract.Record(
            namespaceGeneration: generation,
            scope: scope,
            key: key,
            value: value,
            revision: revision,
            observedRevision: observedRevision,
            writerID: writer
        )
    }

    private static func check(_ condition: @autoclosure () -> Bool) {
        precondition(condition())
    }

    private static func throwsError(_ expected: TVCloudSyncContract.Error, _ operation: () throws -> Void) -> Bool {
        do {
            try operation()
            return false
        } catch let error as TVCloudSyncContract.Error {
            return error == expected
        } catch {
            return false
        }
    }

    private static func throwsAnyError(_ operation: () throws -> Void) -> Bool {
        do {
            try operation()
            return false
        } catch {
            return true
        }
    }
}
#endif
