#if os(tvOS) || KYRO_STANDALONE_TESTS
import Foundation
import CryptoKit
import Network
import Observation

extension TVDirectSyncProtocol {
    /// In-memory staging only. With no proven shared profile, reject an entire
    /// mixed offer rather than silently importing its product subset.
    struct ProductOffer {
        private struct Domain: Codable { let include: Bool; let recordCount: UInt }
        private struct Consent: Codable { let domains: [String: Domain] }
        private struct Summary: Codable {
            let offerSchemaVersion, snapshotSchemaVersion, canonicalPayloadByteCount, chunkCount: Int
            let snapshotID, sourcePlatform, targetPlatform, canonicalPayloadSHA256: String
            let scopes: [[String: String]]
            let consent: Consent
            let recordKindCounts: [String: Int]
            let includesCredentials: Bool
        }
        private let summary: Summary
        private let bytes: Data
        private static let domains: Set<String> = ["settings", "favorites", "subscriptions", "sports-preferences",
            "silo-endpoints", "live-tv-providers", "provider-credentials", "history"]
        init(_ data: Data) throws {
            guard data.count <= maximumOfferBytes else { throw ProtocolError.oversize }
            let s = try JSONDecoder().decode(Summary.self, from: data)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            guard try encoder.encode(s) == data, s.offerSchemaVersion == 1, s.snapshotSchemaVersion == 1,
                  s.sourcePlatform == "ios", s.targetPlatform == "tvos", !s.includesCredentials,
                  let id = UUID(uuidString: s.snapshotID), id.uuidString.lowercased() == s.snapshotID,
                  s.snapshotID != "00000000-0000-0000-0000-000000000000",
                  s.scopes == [["kind": "product"]], Set(s.consent.domains.keys) == Self.domains,
                  (1...maximumSnapshotBytes).contains(s.canonicalPayloadByteCount),
                  s.chunkCount == (s.canonicalPayloadByteCount + chunkDataBytes - 1) / chunkDataBytes,
                  s.canonicalPayloadSHA256.utf8.count == 64,
                  s.canonicalPayloadSHA256.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) })
            else { throw ProtocolError.invalidTranscript }
            var count = 0
            for (name, domain) in s.consent.domains {
                guard domain.recordCount <= TVCloudSyncContract.maximumRecordCount,
                      domain.include || domain.recordCount == 0,
                      ["settings", "favorites"].contains(name) || !domain.include else {
                    throw ProtocolError.invalidTranscript
                }
                count += Int(domain.recordCount)
            }
            guard (1...TVCloudSyncContract.maximumRecordCount).contains(count),
                  s.recordKindCounts == ["cloud-record-v2": count] else { throw ProtocolError.invalidTranscript }
            summary = s
            bytes = data
        }

        func stage(_ data: Data) throws -> [TVCloudSyncContract.Record] {
            guard data.count == summary.canonicalPayloadByteCount,
                  SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() == summary.canonicalPayloadSHA256
            else { throw ProtocolError.digestMismatch }
            guard var expected = try JSONSerialization.jsonObject(with: bytes) as? [String: Any],
                  let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let rows = object["records"] as? [[String: Any]],
                  rows.count == summary.recordKindCounts["cloud-record-v2"] else { throw ProtocolError.invalidChunk }
            for key in ["offerSchemaVersion", "canonicalPayloadByteCount", "canonicalPayloadSHA256", "chunkCount"] {
                expected.removeValue(forKey: key)
            }
            let options: JSONSerialization.WritingOptions = [.sortedKeys, .withoutEscapingSlashes]
            var records = [TVCloudSyncContract.Record]()
            var canonicalRows = [[String: Any]]()
            var settings = 0
            for row in rows {
                guard let fields = row["record"] as? [String: Any],
                      try JSONSerialization.data(withJSONObject: row, options: options).count <= 8192 else {
                    throw ProtocolError.invalidChunk
                }
                let record = try JSONDecoder().decode(TVCloudSyncContract.Record.self,
                    from: JSONSerialization.data(withJSONObject: fields))
                try record.validate()
                guard record.scope == .product, (records.last?.key.wireValue ?? "") < record.key.wireValue,
                      records.first.map({ $0.namespaceGeneration == record.namespaceGeneration }) ?? true,
                      record.observedRevision.map({ $0 < record.revision }) ?? true else {
                    throw ProtocolError.invalidChunk
                }
                if case .radioLibraryGrid = record.key { settings += 1 }
                var normalized = try JSONSerialization.jsonObject(with: JSONEncoder().encode(record)) as? [String: Any] ?? [:]
                normalized["namespaceGeneration"] = record.namespaceGeneration.uuidString.lowercased()
                normalized["writerID"] = record.writerID.uuidString.lowercased()
                if record.observedRevision == nil { normalized["observedRevision"] = NSNull() }
                canonicalRows.append(["kind": "cloud-record-v2", "record": normalized])
                records.append(record)
            }
            expected["records"] = canonicalRows
            guard summary.consent.domains["settings"]?.recordCount == UInt(settings),
                  summary.consent.domains["favorites"]?.recordCount == UInt(records.count - settings),
                  try JSONSerialization.data(withJSONObject: expected, options: options) == data
            else { throw ProtocolError.invalidChunk }
            return records
        }
    }

    struct Handshake {
        private struct Hello: Codable {
            let type, sessionID, qrSHA256, phoneNonce, phonePublicKey: String
            let protocolVersion: Int
        }
        private struct Ack: Encodable {
            let type = "hello-ack"
            let protocolVersion = 1
            let sessionID, qrSHA256, phoneNonce, tvNonce, tvPublicKey: String
        }
        let acknowledgment: Data
        let code: String
        private let keys: SessionKeys
        private let id: UUID
        private let confirmation: Data
        private var approved = false
        private var received = ReplayGuard()

        init(body: Data, session: PairingSession) throws {
            guard body.count <= maximumHandshakeBodyBytes else { throw ProtocolError.oversize }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            let hello = try JSONDecoder().decode(Hello.self, from: body)
            let qr = session.qr
            let bytes = try qr.canonicalBytes()
            func digest(_ data: Data) -> String {
                SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            }
            func raw(_ text: String) throws -> Data {
                let base = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
                guard text.utf8.count == 43, !text.contains("+"), !text.contains("/"),
                      let data = Data(base64Encoded: base + "="), data.count == 32,
                      data.base64EncodedString() == base + "=" else { throw ProtocolError.invalidTranscript }
                return data
            }
            guard try encoder.encode(hello) == body, hello.type == "hello", hello.protocolVersion == 1,
                  hello.sessionID == qr.sessionID, hello.qrSHA256 == digest(bytes),
                  hello.phonePublicKey != qr.tvPublicKey else { throw ProtocolError.invalidTranscript }
            id = session.id
            let nonce = Data((0..<32).map { _ in UInt8.random(in: .min ... .max) })
            let transcript = try Transcript(sessionID: session.id, canonicalQRBytes: bytes,
                televisionNonce: nonce, phoneNonce: raw(hello.phoneNonce),
                televisionPublicKey: session.privateKey.publicKey.rawRepresentation,
                phonePublicKey: raw(hello.phonePublicKey))
            keys = try deriveSessionKeys(localPrivateKey: session.privateKey,
                peerPublicKeyBytes: transcript.phonePublicKey, transcript: transcript)
            code = keys.shortAuthenticationString
            confirmation = try encoder.encode(["decision": "confirmed", "transcriptSHA256": digest(transcript.bindingBytes)])
            let ack = try encoder.encode(Ack(sessionID: qr.sessionID, qrSHA256: hello.qrSHA256,
                phoneNonce: hello.phoneNonce, tvNonce: nonce.base64EncodedString()
                    .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
                    .replacingOccurrences(of: "=", with: ""), tvPublicKey: qr.tvPublicKey))
            guard ack.count <= maximumHandshakeBodyBytes else { throw ProtocolError.oversize }
            let wire = withUnsafeBytes(of: UInt32(ack.count).bigEndian) { Data($0) }
            acknowledgment = wire + ack
        }

        mutating func approve() throws -> Data {
            guard !approved else { throw ProtocolError.invalidSequence }
            let header = aad(sessionID: id, direction: .televisionToPhone, sequence: 1, type: .sasConfirm)
            let sealed = try seal(confirmation, key: keys.televisionToPhone, aad: header)
            let wire = try AuthenticatedFrame(sessionID: id, direction: .televisionToPhone, sequence: 1,
                type: .sasConfirm, nonce: sealed.nonce, ciphertextAndTag: sealed.ciphertextAndTag).encode()
            approved = true
            return wire
        }

        mutating func verify(_ wire: Data) throws {
            guard approved else { throw ProtocolError.invalidSequence }
            let frame = try AuthenticatedFrame.decode(wire, expectedSessionID: id)
            guard frame.direction == .phoneToTelevision, frame.type == .sasConfirm, frame.sequence == 1
            else { throw ProtocolError.invalidFrameHeader }
            let header = aad(sessionID: id, direction: frame.direction, sequence: 1, type: .sasConfirm)
            guard try open(nonce: frame.nonce, ciphertextAndTag: frame.ciphertextAndTag,
                           key: keys.phoneToTelevision, aad: header) == confirmation
            else { throw ProtocolError.authenticationFailed }
            try received.acceptAuthenticated(frame)
        }
    }
}

@MainActor @Observable
final class TVDirectSyncReceiver {
    typealias Wire = TVDirectSyncProtocol
    enum Phase: Equatable { case idle, waiting(Data), compare(String), confirming, paired, failed, expired }
    private(set) var phase = Phase.idle
    private var session: Wire.PairingSession?
    private var handshake: Wire.Handshake?
    private var listener: NWListener?
    private var peer: NWConnection?
    private var expiry: Task<Void, Never>?
    private var timeout: Task<Void, Never>?
    private var seconds: UInt64 { UInt64(max(0, Date().timeIntervalSince1970)) }

    func start() {
        stop()
        do {
            let lease = try Wire.PairingSession()
            let qr = try lease.qr.canonicalBytes()
            let server = try NWListener(using: .tcp)
            session = lease
            listener = server
            var service = NWListener.Service(name: lease.serviceInstance, type: lease.qr.serviceType)
            service.noAutoRename = true
            server.service = service
            server.stateUpdateHandler = { [weak self, weak server] state in
                Task { @MainActor in
                    guard let self, let server, self.listener === server else { return }
                    switch state {
                    case .ready: if self.peer == nil { self.phase = .waiting(qr) }
                    case .failed, .cancelled: self.stop(.failed)
                    default: break
                    }
                }
            }
            server.newConnectionHandler = { [weak self, weak server] connection in
                Task { @MainActor in
                    guard let self, let server, self.listener === server, self.peer == nil,
                          case .waiting = self.phase, self.active() else { connection.cancel(); return }
                    self.accept(connection)
                }
            }
            expiry = Task { [weak self] in
                try? await Task.sleep(until: lease.createdAt.advanced(by: .seconds(120)), clock: .continuous)
                guard !Task.isCancelled, self?.session?.id == lease.id else { return }
                self?.stop(.expired)
            }
            server.start(queue: .main)
        } catch { stop(.failed) }
    }

    private func active() -> Bool {
        guard let session else { return false }
        do { try session.ensureActive(now: .now, unixSeconds: seconds); return true }
        catch { stop(.expired); return false }
    }

    private func accept(_ connection: NWConnection) {
        peer = connection
        connection.start(queue: .main)
        timeout = Task { [weak self, weak connection] in
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled, let connection, self?.peer === connection else { return }
            self?.reject(connection)
        }
        Task { [weak self] in
            do {
                let body = try await Self.read(connection, handshake: true)
                guard let self, self.peer === connection, self.active(), let session = self.session else { return }
                let exchange = try Wire.Handshake(body: body, session: session)
                try await Self.send(exchange.acknowledgment, connection)
                guard self.peer === connection, self.active() else { return }
                self.timeout?.cancel()
                self.handshake = exchange
                self.phase = .compare(exchange.code)
            } catch { self?.reject(connection) }
        }
    }

    private func reject(_ connection: NWConnection) {
        guard peer === connection, active() else { return }
        peer = nil
        connection.cancel()
        timeout?.cancel()
        handshake = nil
        do {
            guard var lease = session else { return }
            try lease.recordFailedPreAuthenticationAttempt(now: .now, unixSeconds: seconds)
            session = lease
            phase = .waiting(try lease.qr.canonicalBytes())
        } catch { stop(.failed) }
    }

    func confirm() {
        guard case .compare = phase, let connection = peer, active(), var exchange = handshake else { return }
        phase = .confirming
        handshake = nil
        Task {
            do {
                guard peer === connection, active() else { return }
                try await Self.send(exchange.approve(), connection)
                guard peer === connection, active() else { return }
                let wire = try await Self.read(connection, handshake: false)
                guard peer === connection, active() else { return }
                try exchange.verify(wire)
                try session?.consumeSuccessfulTransfer(now: .now, unixSeconds: seconds)
                stop(.paired)
            } catch { if peer === connection { stop(.failed) } }
        }
    }

    func stop(_ result: Phase = .idle) {
        expiry?.cancel()
        timeout?.cancel()
        listener?.cancel()
        peer?.cancel()
        listener = nil
        peer = nil
        handshake = nil
        session = nil
        phase = result
    }

    private static func send(_ data: Data, _ connection: NWConnection) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection.send(content: data, completion: .contentProcessed { error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume() }
            })
        }
    }

    private static func read(_ connection: NWConnection, handshake: Bool) async throws -> Data {
        func exact(_ count: Int) async throws -> Data {
            try await withCheckedThrowingContinuation { continuation in
                connection.receive(minimumIncompleteLength: count, maximumLength: count) { data, _, _, error in
                    guard error == nil, let data, data.count == count else {
                        continuation.resume(throwing: Wire.ProtocolError.invalidLength); return
                    }
                    continuation.resume(returning: data)
                }
            }
        }
        let prefix = try await exact(4)
        let size = prefix.reduce(0) { ($0 << 8) | Int($1) }
        guard (handshake ? 1...1024 : 56...16440).contains(size) else { throw Wire.ProtocolError.invalidLength }
        let body = try await exact(size)
        return handshake ? body : prefix + body
    }
}
#endif
