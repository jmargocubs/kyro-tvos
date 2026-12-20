#if KYRO_STANDALONE_TESTS
import Foundation
import CryptoKit

@main
enum TVCloudRestoreFoundationHostChecks {
    private static var assertionCount = 0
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
        try directSyncCryptoMatchesBothPeersAndBindsHeaders()
        try directSyncPairingLeaseIsBoundedAndSingleUse()
        #if KYRO_PHONE_INTEROP
        try phoneInterop()
        #endif
        if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "--review-direct-snapshot" {
            try reviewDirectSnapshotFixture(at: URL(fileURLWithPath: CommandLine.arguments[2]))
        } else {
            check(CommandLine.arguments.count == 1)
        }
        print("TV cloud restore/contract foundation: \(assertionCount) assertions passed")
    }

    private static func directSyncCryptoMatchesBothPeersAndBindsHeaders() throws {
        let tvKey = TVDirectSyncProtocol.makeEphemeralKey()
        let phoneKey = TVDirectSyncProtocol.makeEphemeralKey()
        let session = UUID(uuidString: "00112233-4455-4677-8899-aabbccddeeff")!
        let qr = Data("canonical QR test vector".utf8)
        let tvNonce = Data(repeating: 0x11, count: 32)
        let phoneNonce = Data(repeating: 0x22, count: 32)
        let transcript = try TVDirectSyncProtocol.Transcript(
            sessionID: session, canonicalQRBytes: qr, televisionNonce: tvNonce,
            phoneNonce: phoneNonce,
            televisionPublicKey: tvKey.publicKey.rawRepresentation,
            phonePublicKey: phoneKey.publicKey.rawRepresentation)
        let tvKeys = try TVDirectSyncProtocol.deriveSessionKeys(
            localPrivateKey: tvKey, peerPublicKeyBytes: phoneKey.publicKey.rawRepresentation,
            transcript: transcript)
        let phoneKeys = try TVDirectSyncProtocol.deriveSessionKeys(
            localPrivateKey: phoneKey, peerPublicKeyBytes: tvKey.publicKey.rawRepresentation,
            transcript: transcript)
        check(tvKeys.shortAuthenticationString.count == 6)
        check(tvKeys.shortAuthenticationString == phoneKeys.shortAuthenticationString)

        let uuidBytes = TVDirectSyncProtocol.sessionIDBytes(session)
        check(Array(uuidBytes) == [0x00, 0x11, 0x22, 0x33, 0x44, 0x55, 0x46, 0x77,
                                   0x88, 0x99, 0xaa, 0xbb, 0xcc, 0xdd, 0xee, 0xff])
        let aad = TVDirectSyncProtocol.aad(sessionID: session, direction: .phoneToTelevision,
                                            sequence: 1, type: .sasConfirm)
        check(aad.count == 28)
        check(Array(aad.prefix(2)) == [0, 1])
        check(Array(aad.suffix(10)) == [0, 0, 0, 0, 0, 0, 0, 0, 1, 1])
        let plaintext = Data("confirmed".utf8)
        let sealed = try TVDirectSyncProtocol.seal(plaintext, key: phoneKeys.phoneToTelevision, aad: aad)
        check(sealed.nonce.count == 12)
        let opened = try TVDirectSyncProtocol.open(nonce: sealed.nonce,
                                                    ciphertextAndTag: sealed.ciphertextAndTag,
                                                    key: tvKeys.phoneToTelevision, aad: aad)
        check(opened == plaintext)
        var badAAD = aad; badAAD[badAAD.count - 1] ^= 1
        check(throwsAnyError {
            _ = try TVDirectSyncProtocol.open(nonce: sealed.nonce,
                                               ciphertextAndTag: sealed.ciphertextAndTag,
                                               key: tvKeys.phoneToTelevision, aad: badAAD)
        })
        check(throwsAnyError {
            _ = try TVDirectSyncProtocol.deriveSessionKeys(
                localPrivateKey: tvKey, peerPublicKeyBytes: Data(repeating: 0, count: 32),
                transcript: transcript)
        })

        let frame = TVDirectSyncProtocol.AuthenticatedFrame(
            sessionID: session, direction: .phoneToTelevision, sequence: 1, type: .sasConfirm,
            nonce: sealed.nonce, ciphertextAndTag: sealed.ciphertextAndTag)
        let wire = try frame.encode()
        let decoded = try TVDirectSyncProtocol.AuthenticatedFrame.decode(wire, expectedSessionID: session)
        check(decoded == frame)
        check(throwsAnyError {
            _ = try TVDirectSyncProtocol.AuthenticatedFrame.decode(wire, expectedSessionID: UUID())
        })
        var replayGuard = TVDirectSyncProtocol.ReplayGuard()
        try replayGuard.acceptAuthenticated(decoded)
        check(throwsAnyError { try replayGuard.acceptAuthenticated(decoded) })
        let gap = TVDirectSyncProtocol.AuthenticatedFrame(
            sessionID: session, direction: .phoneToTelevision, sequence: 3, type: .cancel,
            nonce: Data(repeating: 0x33, count: 12), ciphertextAndTag: Data(repeating: 0, count: 16))
        check(throwsAnyError { try replayGuard.acceptAuthenticated(gap) })

        let payload = Data((0..<20_000).map { UInt8($0 & 0xff) })
        let payloadDigest = Data(SHA256.hash(data: payload))
        var assembler = try TVDirectSyncProtocol.ChunkAssembler(
            byteCount: payload.count, chunkCount: 2, sha256: payloadDigest)
        check(throwsAnyError { _ = try assembler.completeData() })
        check(throwsAnyError { try assembler.append(index: 0, offset: 1, data: payload.prefix(16_378)) })
        try assembler.append(index: 0, offset: 0, data: payload.prefix(16_378))
        try assembler.append(index: 1, offset: 16_378, data: payload.suffix(3_622))
        check(try! assembler.completeData() == payload)
        check(throwsAnyError {
            _ = try TVDirectSyncProtocol.ChunkAssembler(byteCount: payload.count,
                                                        chunkCount: 1, sha256: payloadDigest)
        })
    }

    private static func directSyncPairingLeaseIsBoundedAndSingleUse() throws {
        let clock = ContinuousClock()
        let now = clock.now
        let unix = UInt64(Date().timeIntervalSince1970)
        let fixedID = UUID(uuidString: "00112233-4455-4677-8899-aabbccddeeff")!
        let nonce = Data(repeating: 0x5a, count: 32)
        let key = TVDirectSyncProtocol.makeEphemeralKey()
        var session = try TVDirectSyncProtocol.PairingSession(
            now: now, unixSeconds: unix, id: fixedID, tvNonce: nonce, privateKey: key)
        let qrBytes = try session.qr.canonicalBytes()
        let qrObject = try JSONSerialization.jsonObject(with: qrBytes) as! [String: Any]
        check(Set(qrObject.keys) == ["protocolVersion", "sessionID", "sessionNonce", "serviceInstance",
                                    "serviceType", "expiresAtUnixSeconds", "tvPublicKey"])
        check(qrObject["protocolVersion"] as? Int == 1)
        check(qrObject["sessionID"] as? String == fixedID.uuidString.lowercased())
        check(qrObject["serviceType"] as? String == "_kyrosync._tcp")
        check(qrObject["expiresAtUnixSeconds"] as? UInt64 == unix + 120)
        check((qrObject["sessionNonce"] as? String)?.contains("=") == false)
        let secondQRBytes = try session.qr.canonicalBytes()
        check(qrBytes == secondQRBytes)
        try session.ensureActive(now: now, unixSeconds: unix)
        for _ in 0..<2 { try session.recordFailedPreAuthenticationAttempt(now: now, unixSeconds: unix) }
        check(throwsAnyError { try session.recordFailedPreAuthenticationAttempt(now: now, unixSeconds: unix) })
        check(throwsAnyError { try session.ensureActive(now: now, unixSeconds: unix) })

        var oneShot = try TVDirectSyncProtocol.PairingSession(
            now: now, unixSeconds: unix, id: fixedID, tvNonce: nonce, privateKey: key)
        try oneShot.consumeSuccessfulTransfer(now: now, unixSeconds: unix)
        check(oneShot.transferConsumed)
        check(throwsAnyError { try oneShot.ensureActive(now: now, unixSeconds: unix) })
        check(throwsAnyError {
            try oneShot.ensureActive(now: now + .seconds(121), unixSeconds: unix + 121)
        })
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

        let waiting = TVDirectSyncProgress(stage: .receiving, completedRecords: 0, totalRecords: nil)
        check(waiting.fraction == nil)
        check(waiting.countLabel == nil)
        let transfer = TVDirectSyncProgress(stage: .receiving, completedRecords: 2, totalRecords: 5)
        check(transfer.fraction == 0.4)
        check(transfer.countLabel == "2 of 5 records")
        let review = TVDirectSyncProgress(stage: .review, completedRecords: 5, totalRecords: 5)
        check(review.fraction == nil)
        let impossibleTransfer = TVDirectSyncProgress(stage: .receiving, completedRecords: 6, totalRecords: 5)
        check(!impossibleTransfer.isValid)
        check(impossibleTransfer.fraction == nil)
        let negativeTransfer = TVDirectSyncProgress(stage: .receiving, completedRecords: -1, totalRecords: 5)
        check(!negativeTransfer.isValid)
        check(TVDirectSyncStage.awaitingLocalApproval.title == "Confirm the match on this TV")
    }

    /// Test-only review of the counterpart's proposal fixture. This does not
    /// introduce a production Direct Sync decoder; it validates the closed
    /// proposal shape and hands embedded Cloud v2 records to the existing v2
    /// decoder so the platforms agree on those unchanged records.
    private static func reviewDirectSnapshotFixture(at url: URL) throws {
        try reviewProductOffer(url.deletingLastPathComponent().appendingPathComponent("KyroDirectSyncSnapshotV1UnresolvedProfile.json"))
        let data = try Data(contentsOf: url)
        let root = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        let expectedTopLevel: Set<String> = [
            "snapshotSchemaVersion", "snapshotID", "sourcePlatform", "targetPlatform",
            "scopes", "consent", "recordKindCounts", "includesCredentials", "records"
        ]
        check(Set(root.keys) == expectedTopLevel)
        check(root["phoneSummaryConfirmed"] == nil && root["tvOfferConfirmed"] == nil)
        let canonical = try JSONSerialization.data(
            withJSONObject: root,
            options: [.sortedKeys, .withoutEscapingSlashes]
        )
        let fixtureBytes = data.last == 0x0A ? Data(data.dropLast()) : data
        check(canonical == fixtureBytes)
        check(root["snapshotSchemaVersion"] as? Int == 1)
        check(root["sourcePlatform"] as? String == "ios")
        check(root["targetPlatform"] as? String == "tvos")
        check(UUID(uuidString: root["snapshotID"] as? String ?? "") != nil)

        let domains = (root["consent"] as! [String: Any])["domains"] as! [String: Any]
        let expectedDomains: Set<String> = [
            "settings", "favorites", "subscriptions", "sports-preferences",
            "silo-endpoints", "live-tv-providers", "provider-credentials", "history"
        ]
        check(Set(domains.keys) == expectedDomains)
        for raw in domains.values {
            let domain = raw as! [String: Any]
            check(domain["include"] is Bool)
            check((domain["recordCount"] as? Int).map { $0 >= 0 } == true)
        }

        let rawRecords = root["records"] as! [[String: Any]]
        check(rawRecords.count <= 20_000)
        check(data.count <= 2 * 1_024 * 1_024)
        let rawScopes = root["scopes"] as! [[String: Any]]
        let declaredScopeTags = try rawScopes.map { scope in
            if scope["kind"] as? String == "product" { return "product" }
            return try directScopeTag(scope)
        }
        check(declaredScopeTags == declaredScopeTags.sorted())
        check(Set(declaredScopeTags).count == declaredScopeTags.count)
        let advertisedKindCounts = root["recordKindCounts"] as! [String: Any]
        var actualKindCounts: [String: Int] = [:]
        var actualDomainCounts = Dictionary(uniqueKeysWithValues: expectedDomains.map { ($0, 0) })
        var sortKeys: [String] = []
        var providers: [String: String] = [:]
        var credentials: [String: String] = [:]
        var providerScopes: [String: String] = [:]
        var credentialScopes: [String: String] = [:]
        var recordScopeTags = Set<String>()

        for item in rawRecords {
            let kind = item["kind"] as! String
            actualKindCounts[kind, default: 0] += 1
            let identity: String
            let scopeTag: String

            switch kind {
            case "cloud-record-v2":
                check(Set(item.keys) == ["kind", "record"])
                let recordObject = item["record"] as! [String: Any]
                let recordData = try JSONSerialization.data(withJSONObject: recordObject, options: [.sortedKeys])
                let record = try JSONDecoder().decode(TVCloudSyncContract.Record.self, from: recordData)
                try record.validate()
                let key = record.key.wireValue
                identity = key
                switch record.key {
                case .radioLibraryGrid: actualDomainCounts["settings", default: 0] += 1
                case .radioBrowserFavorite: actualDomainCounts["favorites", default: 0] += 1
                }
                scopeTag = record.scope.directSnapshotSortTag

            case "live-tv-provider-v1":
                check(item["recordSchemaVersion"] as? Int == 1)
                check(item["operation"] as? String == "upsert")
                let id = item["stableID"] as! String
                check(UUID(uuidString: id) != nil)
                check(item["revision"] as? Int ?? 0 > 0)
                let providerScope = item["scope"] as! [String: Any]
                check(providerScope["kind"] as? String == "silo-profile")
                scopeTag = try directScopeTag(providerScope)
                let provider = item["provider"] as! [String: Any]
                check(Set(provider.keys) == ["displayName", "format", "serverURL"])
                let format = provider["format"] as? String
                check(format == "xtream" || format == "m3u")
                let rawURL = provider["serverURL"] as! String
                let components = URLComponents(string: rawURL)
                check((components?.scheme == "http" || components?.scheme == "https")
                      && components?.host != nil && components?.user == nil
                      && components?.password == nil && components?.query == nil
                      && components?.fragment == nil)
                providers[id] = rawURL
                providerScopes[id] = scopeTag
                identity = id
                actualDomainCounts["live-tv-providers", default: 0] += 1

            case "live-tv-provider-credentials-v1":
                check(item["recordSchemaVersion"] as? Int == 1)
                check(item["operation"] as? String == "upsert")
                let id = item["stableID"] as! String
                let providerID = item["providerID"] as! String
                check(id == providerID && UUID(uuidString: id) != nil)
                check(item["revision"] as? Int ?? 0 > 0)
                let providerScope = item["scope"] as! [String: Any]
                check(providerScope["kind"] as? String == "silo-profile")
                scopeTag = try directScopeTag(providerScope)
                let payload = item["credentials"] as! [String: Any]
                check(Set(payload.keys) == ["username", "password"])
                check(payload["username"] as? String == "DIRECT_SYNC_FIXTURE_ONLY")
                check(payload["password"] as? String == "DIRECT_SYNC_FIXTURE_ONLY")
                credentials[id] = providerID
                credentialScopes[id] = scopeTag
                identity = id
                actualDomainCounts["provider-credentials", default: 0] += 1

            default:
                throw TVCloudSyncContract.Error.invalidRecord
            }
            recordScopeTags.insert(scopeTag)
            sortKeys.append("\(scopeTag)|\(kind)|\(identity)")
        }

        check(sortKeys == sortKeys.sorted())
        check(Set(sortKeys).count == sortKeys.count)
        check(recordScopeTags.isSubset(of: Set(declaredScopeTags)))
        check(actualKindCounts.count == advertisedKindCounts.count)
        for (kind, count) in actualKindCounts {
            check(advertisedKindCounts[kind] as? Int == count)
        }
        let includesCredentials = root["includesCredentials"] as? Bool
        check(includesCredentials == !credentials.isEmpty)
        let credentialDomain = domains["provider-credentials"] as! [String: Any]
        let providerDomain = domains["live-tv-providers"] as! [String: Any]
        check((credentialDomain["include"] as? Bool == true)
              == (credentialDomain["recordCount"] as? Int ?? 0 > 0))
        check(credentialDomain["include"] as? Bool != true || providerDomain["include"] as? Bool == true)
        for (domainName, raw) in domains {
            let domain = raw as! [String: Any]
            check(domain["recordCount"] as? Int == actualDomainCounts[domainName])
            if domain["include"] as? Bool == false { check(actualDomainCounts[domainName] == 0) }
        }
        check(Set(providers.keys) == Set(credentials.keys))
        check(providerScopes == credentialScopes)
        check(providers.count == 1 && credentials.count == 1)
    }

    private static func directScopeTag(_ scope: [String: Any]) throws -> String {
        guard scope["kind"] as? String == "silo-profile",
              let principal = scope["serverPrincipal"] as? String,
              let account = scope["account"] as? String,
              let profile = scope["profile"] as? String,
              [principal, account, profile].allSatisfy({ UUID(uuidString: $0) != nil && $0 == $0.lowercased() }) else {
            throw TVCloudSyncContract.Error.invalidRecord
        }
        return "silo-profile/\(principal.lowercased())/\(account.lowercased())/\(profile.lowercased())"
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

    private static func reviewProductOffer(_ url: URL) throws {
        typealias Offer = TVDirectSyncProtocol.ProductOffer
        let options: JSONSerialization.WritingOptions = [.sortedKeys, .withoutEscapingSlashes]
        let root = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
        func make(_ object: [String: Any]) throws -> (Offer, Data) {
            var summary = object
            let data = try JSONSerialization.data(withJSONObject: object, options: options)
            summary.removeValue(forKey: "records")
            summary["offerSchemaVersion"] = 1
            summary["chunkCount"] = 1
            summary["canonicalPayloadByteCount"] = data.count
            summary["canonicalPayloadSHA256"] = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            return try (Offer(JSONSerialization.data(withJSONObject: summary, options: options)), data)
        }
        let (offer, payload) = try make(root)
        let staged = try offer.stage(payload)
        check(staged.count == 2)
        check((try? offer.stage(payload + Data([0]))) == nil)
        for key in ["includesCredentials", "targetPlatform", "unknown"] {
            var bad = root
            bad[key] = key == "targetPlatform" ? "ios" as Any : true
            check((try? make(bad)) == nil)
        }
        let rows = root["records"] as! [[String: Any]]
        var extra = rows[0]
        extra["approved"] = true
        for invalid in [[rows[0], rows[0]], [rows[1], rows[0]], [extra, rows[1]]] {
            var bad = root
            bad["records"] = invalid
            let (summary, data) = try make(bad)
            check((try? summary.stage(data)) == nil)
        }
    }

    #if KYRO_PHONE_INTEROP
    private static func phoneInterop() throws {
        typealias Phone = KyroDirectSyncProtocolV1
        typealias Crypto = KyroDirectSyncCryptoPrimitives
        typealias TV = TVDirectSyncProtocol
        let session = try TV.PairingSession()
        let bytes = try session.qr.canonicalBytes()
        let qr = try Phone.QRPayload.decode(bytes, nowUnixSeconds: UInt64(Date().timeIntervalSince1970))
        let key = Crypto.makeEphemeralKey()
        let nonce = Data(repeating: 42, count: 32)
        let hello = Phone.Hello(qr: qr, canonicalQR: bytes, phoneNonce: nonce,
                                phonePublicKey: key.publicKey.rawRepresentation)
        let body = Data(try hello.framed().dropFirst(4))
        var tv = try TV.Handshake(body: body, session: session)
        let ack = try Phone.HandshakeFrame.decodeHelloAck(tv.acknowledgment)
        let remote = try ack.validate(qr: qr, qrBytes: bytes, expectedPhoneNonce: nonce)
        let transcript = try Crypto.Transcript(sessionID: session.id, canonicalQRBytes: bytes,
            televisionNonce: remote.tvNonce, phoneNonce: nonce, televisionPublicKey: remote.tvPublicKey,
            phonePublicKey: key.publicKey.rawRepresentation)
        let keys = try Crypto.deriveSessionKeys(localPrivateKey: key, peerPublicKeyBytes: remote.tvPublicKey,
                                                role: .phone, transcript: transcript)
        check(keys.shortAuthenticationString == tv.code)
        let hash = SHA256.hash(data: transcript.bindingBytes).map { String(format: "%02x", $0) }.joined()
        let payload = try JSONSerialization.data(withJSONObject: ["decision":"confirmed", "transcriptSHA256":hash],
                                                  options: [.sortedKeys])
        var tx = Phone.NonceRegistry(), rx = Phone.NonceRegistry()
        let frame = Phone.Frame(header: .init(sessionID: session.id, direction: .phoneToTelevision,
                                              sequence: 1, type: .sasConfirm), plaintext: payload)
        let wire = try frame.encode(using: keys.phoneToTelevision, nonceRegistry: &tx)
        check((try? tv.verify(wire)) == nil)
        let response = try tv.approve()
        let decoded = try Phone.Frame.decode(response, expectedSessionID: session.id,
            expectedDirection: .televisionToPhone, using: keys.televisionToPhone, nonceRegistry: &rx)
        check(decoded.plaintext == payload && decoded.header.type == .sasConfirm && decoded.header.sequence == 1)
        check((try? tv.approve()) == nil)
        check((try? tv.verify(response)) == nil)
        var corrupt = wire
        corrupt[corrupt.count - 1] ^= 1
        check((try? tv.verify(corrupt)) == nil)
        try tv.verify(wire)
        check((try? tv.verify(wire)) == nil)
        let foreign = try TV.PairingSession()
        check((try? TV.Handshake(body: body, session: foreign)) == nil)
        for bad in [body + Data([32]), Data(repeating: 0, count: 1025),
                    Data("{\"type\":\"hello\",".utf8) + body.dropFirst()] {
            check((try? TV.Handshake(body: bad, session: session)) == nil)
        }
    }
    #endif

    private static func check(
        _ condition: @autoclosure () -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        assertionCount += 1
        precondition(condition(), "Assertion \(assertionCount) failed at \(file):\(line)")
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

private extension TVCloudSyncContract.Scope {
    var directSnapshotSortTag: String {
        switch self {
        case .product:
            "product"
        case .profile(let serverPrincipal, let account, let profile):
            "silo-profile/\(serverPrincipal.lowercased())/\(account.lowercased())/\(profile.lowercased())"
        }
    }
}
#endif
