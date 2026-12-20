#if os(tvOS) || KYRO_STANDALONE_TESTS
import Foundation

/// Transport-neutral mirror of iOS `KyroCloudSyncContract` v2.
/// This type has no CloudKit dependency and is not a credential/container API.
enum TVCloudSyncContract {
    static let schemaVersion = 2
    static let maximumRecordCount = 20_000
    static let maximumEncodedBytes = 2 * 1_024 * 1_024

    enum Scope: Equatable, Hashable, Sendable, Codable {
        case product
        case profile(serverPrincipal: String, account: String, profile: String)

        private enum CodingKeys: String, CodingKey { case kind, serverPrincipal, account, profile }
        private enum Kind: String, Codable { case product, profile }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            switch try container.decode(Kind.self, forKey: .kind) {
            case .product:
                self = .product
            case .profile:
                self = .profile(
                    serverPrincipal: try container.decode(String.self, forKey: .serverPrincipal),
                    account: try container.decode(String.self, forKey: .account),
                    profile: try container.decode(String.self, forKey: .profile)
                )
            }
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .product:
                try container.encode(Kind.product, forKey: .kind)
            case .profile(let serverPrincipal, let account, let profile):
                try container.encode(Kind.profile, forKey: .kind)
                try container.encode(serverPrincipal, forKey: .serverPrincipal)
                try container.encode(account, forKey: .account)
                try container.encode(profile, forKey: .profile)
            }
        }
    }

    enum Key: Equatable, Hashable, Sendable, Codable {
        case radioLibraryGrid
        case radioBrowserFavorite(stationUUID: UUID)

        var wireValue: String {
            switch self {
            case .radioLibraryGrid: "radio.libraryGrid"
            case .radioBrowserFavorite(let id): "radio.favorite.browser/\(id.uuidString.lowercased())"
            }
        }

        init?(wireValue: String) {
            if wireValue == "radio.libraryGrid" {
                self = .radioLibraryGrid
            } else if wireValue.hasPrefix("radio.favorite.browser/"),
                      let id = UUID(uuidString: String(wireValue.dropFirst("radio.favorite.browser/".count))) {
                self = .radioBrowserFavorite(stationUUID: id)
            } else {
                return nil
            }
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            guard let key = Key(wireValue: try container.decode(String.self)) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown sync key")
            }
            self = key
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(wireValue)
        }
    }

    enum Value: Equatable, Sendable, Codable {
        case boolean(Bool)
        case membership(Bool)
        case reset

        private enum CodingKeys: String, CodingKey { case kind, boolean }
        private enum Kind: String, Codable { case boolean, membership, reset }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            switch try container.decode(Kind.self, forKey: .kind) {
            case .boolean: self = .boolean(try container.decode(Bool.self, forKey: .boolean))
            case .membership: self = .membership(try container.decode(Bool.self, forKey: .boolean))
            case .reset: self = .reset
            }
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .boolean(let value):
                try container.encode(Kind.boolean, forKey: .kind)
                try container.encode(value, forKey: .boolean)
            case .membership(let value):
                try container.encode(Kind.membership, forKey: .kind)
                try container.encode(value, forKey: .boolean)
            case .reset:
                try container.encode(Kind.reset, forKey: .kind)
            }
        }
    }

    struct Record: Codable, Equatable, Sendable {
        let schemaVersion: Int
        let namespaceGeneration: UUID
        let scope: Scope
        let key: Key
        let value: Value
        let revision: UInt64
        let observedRevision: UInt64?
        let writerID: UUID

        init(
            namespaceGeneration: UUID,
            scope: Scope,
            key: Key,
            value: Value,
            revision: UInt64,
            observedRevision: UInt64? = nil,
            writerID: UUID
        ) {
            self.schemaVersion = TVCloudSyncContract.schemaVersion
            self.namespaceGeneration = namespaceGeneration
            self.scope = scope
            self.key = key
            self.value = value
            self.revision = revision
            self.observedRevision = observedRevision
            self.writerID = writerID
        }

        func validate() throws {
            guard schemaVersion == TVCloudSyncContract.schemaVersion,
                  revision > 0,
                  writerID != UUID.zero,
                  namespaceGeneration != UUID.zero,
                  scope.isValid,
                  key.accepts(value) else { throw Error.invalidRecord }
            if case .membership(true) = value,
               let observedRevision,
               observedRevision >= revision {
                throw Error.invalidRecord
            }
        }
    }

    enum Error: Swift.Error, Equatable {
        case invalidRecord
        case namespaceMismatch
        case conflictingPayload
        case staleAddition
        case tooManyRecords
        case tooLarge
    }

    struct OperationEpoch: Equatable, Sendable {
        let account: UUID
        let consent: UInt64

        func isCurrent(account: UUID, consent: UInt64) -> Bool {
            self.account == account && self.consent == consent
        }
    }

    struct RestoreProgress: Equatable, Sendable {
        enum Stage: Equatable, Sendable { case checkingAccount, reading, validating, applying, complete }
        let stage: Stage
        let completedRecords: Int
        let totalRecords: Int?

        var fraction: Double? {
            guard isValid, let totalRecords, totalRecords > 0 else { return nil }
            return min(1, max(0, Double(completedRecords) / Double(totalRecords)))
        }

        var isValid: Bool {
            completedRecords >= 0 && (totalRecords.map { $0 >= completedRecords && $0 >= 0 } ?? true)
        }
    }

    static func restoreGate(
        cloudAccountAvailable: Bool,
        consented: Bool,
        activeScope: Scope?,
        recordScope: Scope?
    ) -> TVCloudRestoreGate {
        guard cloudAccountAvailable else { return .localOnly }
        guard consented else { return .consentRequired }
        guard let activeScope, let recordScope, activeScope.isValid, recordScope.isValid else {
            return .identityUnavailable
        }
        guard activeScope == recordScope else { return .accountMismatch }
        return .allowed
    }

    static func merge(_ lhs: [Record], _ rhs: [Record]) throws -> [Record] {
        guard lhs.count + rhs.count <= maximumRecordCount else { throw Error.tooManyRecords }
        var winners: [RecordIdentity: Record] = [:]
        var generation: UUID?
        for record in lhs + rhs {
            try record.validate()
            if let generation, generation != record.namespaceGeneration { throw Error.namespaceMismatch }
            generation = record.namespaceGeneration
            let identity = RecordIdentity(generation: record.namespaceGeneration, scope: record.scope, key: record.key)
            if let existing = winners[identity] {
                winners[identity] = try preferred(existing, record)
            } else {
                winners[identity] = record
            }
        }
        return winners.values.sorted {
            let left = $0.stableSortKey
            let right = $1.stableSortKey
            return left < right
        }
    }

    static func decode(_ data: Data) throws -> [Record] {
        guard data.count <= maximumEncodedBytes else { throw Error.tooLarge }
        let records = try JSONDecoder().decode([Record].self, from: data)
        guard records.count <= maximumRecordCount else { throw Error.tooManyRecords }
        for record in records { try record.validate() }
        return try merge([], records)
    }

    static func encode(_ records: [Record]) throws -> Data {
        let merged = try merge([], records)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(merged)
        guard data.count <= maximumEncodedBytes else { throw Error.tooLarge }
        return data
    }

    private struct RecordIdentity: Hashable {
        let generation: UUID
        let scope: Scope
        let key: Key
    }

    private static func preferred(_ lhs: Record, _ rhs: Record) throws -> Record {
        guard lhs.scope == rhs.scope, lhs.key == rhs.key,
              lhs.namespaceGeneration == rhs.namespaceGeneration else { throw Error.namespaceMismatch }
        if case .membership(true) = lhs.value, case .membership(false) = rhs.value,
           lhs.revision > rhs.revision, lhs.observedRevision != rhs.revision {
            throw Error.staleAddition
        }
        if case .membership(true) = rhs.value, case .membership(false) = lhs.value,
           rhs.revision > lhs.revision, rhs.observedRevision != lhs.revision {
            throw Error.staleAddition
        }
        if lhs.revision != rhs.revision { return lhs.revision > rhs.revision ? lhs : rhs }
        if lhs.value != rhs.value {
            if lhs.value.isTombstone != rhs.value.isTombstone {
                return lhs.value.isTombstone ? lhs : rhs
            }
            throw Error.conflictingPayload
        }
        return lhs.writerID.uuidString < rhs.writerID.uuidString ? lhs : rhs
    }
}

enum TVCloudRestoreGate: Equatable, Sendable {
    case localOnly
    case consentRequired
    case identityUnavailable
    case accountMismatch
    case allowed
}

/// Presentation state for the future local-network restore flow. This is deliberately
/// transport-neutral: a view may render only stages actually emitted by a pairing/import
/// coordinator, and must not advance these values on a timer.
enum TVDirectSyncStage: Equatable, Sendable {
    case preparingSession
    case waitingForPhone
    case authenticatingPeer
    case awaitingLocalApproval
    case receiving
    case validating
    case review
    case committing
    case complete
    case failed
    case cancelled

    var title: String {
        switch self {
        case .preparingSession: "Preparing secure session"
        case .waitingForPhone: "Waiting for your iPhone"
        case .authenticatingPeer: "Verifying nearby device"
        case .awaitingLocalApproval: "Confirm the match on this TV"
        case .receiving: "Receiving selected settings"
        case .validating: "Checking received data"
        case .review: "Ready for your review"
        case .committing: "Saving selected settings"
        case .complete: "Restore complete"
        case .failed: "Restore could not finish"
        case .cancelled: "Restore cancelled"
        }
    }
}

/// Count-backed transfer progress. `totalRecords == nil` means the peer has not
/// supplied a validated count yet; the UI must show an indeterminate indicator.
struct TVDirectSyncProgress: Equatable, Sendable {
    let stage: TVDirectSyncStage
    let completedRecords: Int
    let totalRecords: Int?

    var isValid: Bool {
        guard completedRecords >= 0 else { return false }
        guard let totalRecords else { return true }
        return totalRecords >= 0 && completedRecords <= totalRecords
    }

    /// Percentage is exposed only during actual transfer and only with valid counts.
    var fraction: Double? {
        guard stage == .receiving, isValid,
              let totalRecords, totalRecords > 0 else { return nil }
        return Double(completedRecords) / Double(totalRecords)
    }

    var countLabel: String? {
        guard isValid, let totalRecords else { return nil }
        return "\(completedRecords) of \(totalRecords) records"
    }
}

private extension TVCloudSyncContract.Scope {
    var isValid: Bool {
        switch self {
        case .product: true
        case .profile(let serverPrincipal, let account, let profile):
            UUID(uuidString: serverPrincipal) != nil
                && UUID(uuidString: account) != nil
                && UUID(uuidString: profile) != nil
        }
    }

    var stableSortComponent: String {
        switch self {
        case .product: "product"
        case .profile(let serverPrincipal, let account, let profile):
            "profile/\(serverPrincipal.lowercased())/\(account.lowercased())/\(profile.lowercased())"
        }
    }
}

private extension TVCloudSyncContract.Record {
    var stableSortKey: String {
        "\(namespaceGeneration.uuidString.lowercased())|\(scope.stableSortComponent)|\(key.wireValue)"
    }
}

private extension TVCloudSyncContract.Key {
    func accepts(_ value: TVCloudSyncContract.Value) -> Bool {
        switch (self, value) {
        case (.radioLibraryGrid, .boolean), (.radioLibraryGrid, .reset),
             (.radioBrowserFavorite, .membership), (.radioBrowserFavorite, .reset): true
        default: false
        }
    }
}

private extension TVCloudSyncContract.Value {
    var isTombstone: Bool {
        if case .membership(false) = self { return true }
        if case .reset = self { return true }
        return false
    }
}

private extension UUID {
    static let zero = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
}
#endif
