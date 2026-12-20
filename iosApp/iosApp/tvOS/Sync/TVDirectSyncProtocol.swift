#if os(tvOS) || KYRO_STANDALONE_TESTS
import CryptoKit
import Foundation

/// tvOS-owned implementation of the jointly approved Direct Sync v1 crypto
/// and authenticated-frame primitives. Network discovery and snapshot import
/// are deliberately separate layers; this file never logs key material.
enum TVDirectSyncProtocol {
    static let version: UInt16 = 1
    static let maximumQRBytes = 2_048
    static let maximumHandshakeBodyBytes = 1_024
    static let maximumOfferBytes = 4_096
    static let maximumSnapshotBytes = 2_097_152
    static let chunkDataBytes = 16_378
    static let maximumChunkCount = 129

    enum Direction: UInt8, Sendable { case phoneToTelevision = 0, televisionToPhone = 1 }
    enum FrameType: UInt8, Sendable {
        case sasConfirm = 1
        case offerSummary = 2
        case offerApproval = 3
        case snapshotChunk = 4
        case cancel = 5
        case reject = 6
        case commitAck = 7
    }

    enum ProtocolError: Error, Equatable {
        case invalidTranscript, localKeyMismatch, peerKeyMismatch, invalidFrameHeader
        case invalidSequence, invalidNonce, authenticationFailed, oversize
        case expired, tooManyFailures, invalidChunk, incompleteTransfer, digestMismatch
        case invalidLength, repeatedNonce, replayOrGap
    }

    struct Transcript: Sendable {
        let sessionID: UUID
        let canonicalQRBytes: Data
        let televisionNonce: Data
        let phoneNonce: Data
        let televisionPublicKey: Data
        let phonePublicKey: Data

        init(sessionID: UUID, canonicalQRBytes: Data, televisionNonce: Data,
             phoneNonce: Data, televisionPublicKey: Data, phonePublicKey: Data) throws {
            guard !Self.isZero(sessionID), (1...maximumQRBytes).contains(canonicalQRBytes.count),
                  televisionNonce.count == 32, phoneNonce.count == 32,
                  televisionPublicKey.count == 32, phonePublicKey.count == 32 else {
                throw ProtocolError.invalidTranscript
            }
            self.sessionID = sessionID
            self.canonicalQRBytes = canonicalQRBytes
            self.televisionNonce = televisionNonce
            self.phoneNonce = phoneNonce
            self.televisionPublicKey = televisionPublicKey
            self.phonePublicKey = phonePublicKey
        }

        var bindingBytes: Data {
            var data = Data("kyro-direct-sync/v1/transcript\0".utf8)
            appendField(Data([0, 1]), to: &data)
            appendField(Data(sessionID.uuidString.lowercased().utf8), to: &data)
            appendField(canonicalQRBytes, to: &data)
            appendField(televisionNonce, to: &data)
            appendField(phoneNonce, to: &data)
            appendField(televisionPublicKey, to: &data)
            appendField(phonePublicKey, to: &data)
            return data
        }

        private func appendField(_ field: Data, to data: inout Data) {
            let length = UInt32(field.count)
            data.append(contentsOf: [UInt8(length >> 24), UInt8((length >> 16) & 0xff),
                                     UInt8((length >> 8) & 0xff), UInt8(length & 0xff)])
            data.append(field)
        }

        private static func isZero(_ id: UUID) -> Bool {
            id.uuidString.replacingOccurrences(of: "-", with: "").allSatisfy { $0 == "0" }
        }
    }

    struct SessionKeys {
        let phoneToTelevision: SymmetricKey
        let televisionToPhone: SymmetricKey
        let shortAuthenticationString: String
    }

    struct PairingQR: Encodable, Equatable, Sendable {
        let protocolVersion: UInt16
        let sessionID: String
        let sessionNonce: String
        let serviceInstance: String
        let serviceType: String
        let expiresAtUnixSeconds: UInt64
        let tvPublicKey: String

        func canonicalBytes() throws -> Data {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            let data = try encoder.encode(self)
            guard data.count <= maximumQRBytes else { throw ProtocolError.oversize }
            return data
        }
    }

    /// One-use QR lease. The wall-clock expiry is for the phone; the television
    /// also enforces monotonic age so clock rollback cannot extend the session.
    struct PairingSession {
        static let lifetimeSeconds: UInt64 = 120
        static let maximumFailedAttempts = 3

        let id: UUID
        let tvNonce: Data
        let privateKey: Curve25519.KeyAgreement.PrivateKey
        let createdAt: ContinuousClock.Instant
        let expiryUnixSeconds: UInt64
        let serviceInstance: String
        private(set) var failedAttempts = 0
        private(set) var transferConsumed = false

        init(now: ContinuousClock.Instant = ContinuousClock().now,
             unixSeconds: UInt64 = UInt64(Date().timeIntervalSince1970),
             id: UUID = UUID(), tvNonce: Data = Data((0..<32).map { _ in UInt8.random(in: .min ... .max) }),
             privateKey: Curve25519.KeyAgreement.PrivateKey = TVDirectSyncProtocol.makeEphemeralKey()) throws {
            guard !TranscriptZero.isZero(id), tvNonce.count == 32,
                  unixSeconds <= UInt64.max - Self.lifetimeSeconds else { throw ProtocolError.invalidTranscript }
            self.id = id
            self.tvNonce = tvNonce
            self.privateKey = privateKey
            self.createdAt = now
            self.expiryUnixSeconds = unixSeconds + Self.lifetimeSeconds
            self.serviceInstance = "Kyro-\(id.uuidString.prefix(8))"
        }

        var qr: PairingQR {
            PairingQR(protocolVersion: version, sessionID: id.uuidString.lowercased(),
                      sessionNonce: Self.base64URL(tvNonce), serviceInstance: serviceInstance,
                      serviceType: "_kyrosync._tcp", expiresAtUnixSeconds: expiryUnixSeconds,
                      tvPublicKey: Self.base64URL(privateKey.publicKey.rawRepresentation))
        }

        func ensureActive(now: ContinuousClock.Instant, unixSeconds: UInt64) throws {
            guard !transferConsumed,
                  now - createdAt < .seconds(Int64(Self.lifetimeSeconds)),
                  unixSeconds <= expiryUnixSeconds else { throw ProtocolError.expired }
            guard failedAttempts < Self.maximumFailedAttempts else { throw ProtocolError.tooManyFailures }
        }

        mutating func recordFailedPreAuthenticationAttempt(now: ContinuousClock.Instant,
                                                            unixSeconds: UInt64) throws {
            try ensureActive(now: now, unixSeconds: unixSeconds)
            failedAttempts += 1
            if failedAttempts >= Self.maximumFailedAttempts { throw ProtocolError.tooManyFailures }
        }

        mutating func consumeSuccessfulTransfer(now: ContinuousClock.Instant,
                                                unixSeconds: UInt64) throws {
            try ensureActive(now: now, unixSeconds: unixSeconds)
            transferConsumed = true
        }

        private static func base64URL(_ data: Data) -> String {
            data.base64EncodedString().replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
        }
    }

    private enum TranscriptZero {
        static func isZero(_ id: UUID) -> Bool {
            id.uuidString.replacingOccurrences(of: "-", with: "").allSatisfy { $0 == "0" }
        }
    }

    static func makeEphemeralKey() -> Curve25519.KeyAgreement.PrivateKey {
        Curve25519.KeyAgreement.PrivateKey()
    }

    static func deriveSessionKeys(localPrivateKey: Curve25519.KeyAgreement.PrivateKey,
                                  peerPublicKeyBytes: Data, transcript: Transcript) throws -> SessionKeys {
        let local = localPrivateKey.publicKey.rawRepresentation
        if local == transcript.televisionPublicKey {
            guard peerPublicKeyBytes == transcript.phonePublicKey else { throw ProtocolError.peerKeyMismatch }
        } else if local == transcript.phonePublicKey {
            guard peerPublicKeyBytes == transcript.televisionPublicKey else { throw ProtocolError.peerKeyMismatch }
        } else {
            throw ProtocolError.localKeyMismatch
        }
        let peer = try Curve25519.KeyAgreement.PublicKey(rawRepresentation: peerPublicKeyBytes)
        let shared = try localPrivateKey.sharedSecretFromKeyAgreement(with: peer)
        let salt = Data(SHA256.hash(data: transcript.bindingBytes))
        func derive(_ label: String) -> SymmetricKey {
            shared.hkdfDerivedSymmetricKey(using: SHA256.self, salt: salt,
                                           sharedInfo: Data(label.utf8), outputByteCount: 32)
        }
        let sasBytes = derive("kyro-direct-sync/v1/sas").withUnsafeBytes { Array($0.prefix(4)) }
        let sasValue = sasBytes.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) } % 1_000_000
        return SessionKeys(phoneToTelevision: derive("kyro-direct-sync/v1/aead/ios-to-tvos"),
                           televisionToPhone: derive("kyro-direct-sync/v1/aead/tvos-to-ios"),
                           shortAuthenticationString: String(format: "%06u", sasValue))
    }

    /// The fixed 28-byte AAD header. UUID bytes are decoded from canonical UUID
    /// text in written/network order (not `UUID`'s platform memory layout).
    static func aad(sessionID: UUID, direction: Direction, sequence: UInt64, type: FrameType) -> Data {
        var bytes = Data([0, 1])
        let hex = sessionID.uuidString.replacingOccurrences(of: "-", with: "")
        var cursor = hex.startIndex
        while cursor < hex.endIndex {
            let next = hex.index(cursor, offsetBy: 2)
            bytes.append(UInt8(hex[cursor..<next], radix: 16)!)
            cursor = next
        }
        bytes.append(direction.rawValue)
        appendUInt64(sequence, to: &bytes)
        bytes.append(type.rawValue)
        return bytes
    }

    static func seal(_ plaintext: Data, key: SymmetricKey, aad: Data) throws -> (nonce: Data, ciphertextAndTag: Data) {
        guard plaintext.count <= 16_384, aad.count == 28 else { throw ProtocolError.oversize }
        let box = try AES.GCM.seal(plaintext, using: key, authenticating: aad)
        return (box.nonce.withUnsafeBytes { Data($0) }, box.ciphertext + box.tag)
    }

    static func open(nonce: Data, ciphertextAndTag: Data, key: SymmetricKey, aad: Data) throws -> Data {
        guard nonce.count == 12, ciphertextAndTag.count >= 16,
              ciphertextAndTag.count <= 16_400, aad.count == 28 else { throw ProtocolError.invalidFrameHeader }
        do {
            let box = try AES.GCM.SealedBox(nonce: AES.GCM.Nonce(data: nonce),
                                            ciphertext: ciphertextAndTag.dropLast(16),
                                            tag: ciphertextAndTag.suffix(16))
            return try AES.GCM.open(box, using: key, authenticating: aad)
        } catch { throw ProtocolError.authenticationFailed }
    }

    static func sessionIDBytes(_ sessionID: UUID) -> Data {
        let hex = sessionID.uuidString.replacingOccurrences(of: "-", with: "")
        var data = Data(); var cursor = hex.startIndex
        while cursor < hex.endIndex {
            let next = hex.index(cursor, offsetBy: 2)
            data.append(UInt8(hex[cursor..<next], radix: 16)!)
            cursor = next
        }
        return data
    }

    static func appendUInt64(_ value: UInt64, to data: inout Data) {
        for shift in stride(from: 56, through: 0, by: -8) { data.append(UInt8((value >> shift) & 0xff)) }
    }

    struct AuthenticatedFrame: Equatable, Sendable {
        let sessionID: UUID
        let direction: Direction
        let sequence: UInt64
        let type: FrameType
        let nonce: Data
        let ciphertextAndTag: Data

        func encode() throws -> Data {
            guard nonce.count == 12, ciphertextAndTag.count >= 16,
                  ciphertextAndTag.count <= 16_400 else { throw ProtocolError.invalidLength }
            let header = TVDirectSyncProtocol.aad(sessionID: sessionID, direction: direction,
                                                 sequence: sequence, type: type)
            let bodyCount = header.count + nonce.count + ciphertextAndTag.count
            guard bodyCount <= 16_440 else { throw ProtocolError.invalidLength }
            var result = Data(); appendUInt32(UInt32(bodyCount), to: &result)
            result.append(header); result.append(nonce); result.append(ciphertextAndTag)
            return result
        }

        static func decode(_ wire: Data, expectedSessionID: UUID) throws -> AuthenticatedFrame {
            guard wire.count >= 4 + 28 + 12 + 16 else { throw ProtocolError.invalidLength }
            let declared = readUInt32(wire, at: 0)
            guard declared == wire.count - 4, declared <= 16_440 else { throw ProtocolError.invalidLength }
            guard wire[4] == 0, wire[5] == 1 else { throw ProtocolError.invalidFrameHeader }
            let sessionBytes = Data(wire[6..<22])
            guard sessionBytes == sessionIDBytes(expectedSessionID) else { throw ProtocolError.invalidFrameHeader }
            guard let direction = Direction(rawValue: wire[22]),
                  let type = FrameType(rawValue: wire[31]) else { throw ProtocolError.invalidFrameHeader }
            let sequence = readUInt64(wire, at: 23)
            guard sequence > 0 else { throw ProtocolError.invalidSequence }
            return AuthenticatedFrame(sessionID: expectedSessionID, direction: direction,
                                      sequence: sequence, type: type,
                                      nonce: Data(wire[32..<44]),
                                      ciphertextAndTag: Data(wire[44..<wire.count]))
        }
    }

    /// Per-session receive guard. Call only after AES-GCM authentication succeeds,
    /// so unauthenticated traffic cannot advance sequence state or poison nonces.
    struct ReplayGuard {
        private var nextSequence: [Direction: UInt64] = [.phoneToTelevision: 1, .televisionToPhone: 1]
        private var seenNonces: [Direction: Set<Data>] = [.phoneToTelevision: [], .televisionToPhone: []]

        mutating func acceptAuthenticated(_ frame: AuthenticatedFrame) throws {
            guard frame.sequence == nextSequence[frame.direction] else { throw ProtocolError.replayOrGap }
            guard frame.nonce.count == 12 else { throw ProtocolError.invalidFrameHeader }
            guard seenNonces[frame.direction, default: []].insert(frame.nonce).inserted else {
                throw ProtocolError.repeatedNonce
            }
            guard frame.sequence < UInt64.max else { throw ProtocolError.invalidSequence }
            nextSequence[frame.direction] = frame.sequence + 1
        }
    }

    struct ChunkAssembler {
        let expectedByteCount: Int
        let expectedChunkCount: Int
        let expectedSHA256: Data
        private(set) var bytes = Data()
        private(set) var nextIndex = 0

        init(byteCount: Int, chunkCount: Int, sha256: Data) throws {
            guard (1...maximumSnapshotBytes).contains(byteCount), sha256.count == 32 else {
                throw ProtocolError.oversize
            }
            let count = (byteCount + chunkDataBytes - 1) / chunkDataBytes
            guard chunkCount == count, (1...maximumChunkCount).contains(chunkCount) else {
                throw ProtocolError.invalidChunk
            }
            self.expectedByteCount = byteCount
            self.expectedChunkCount = chunkCount
            self.expectedSHA256 = sha256
            self.bytes.reserveCapacity(byteCount)
        }

        mutating func append(index: Int, offset: Int, data: Data) throws {
            guard nextIndex < expectedChunkCount, index == nextIndex,
                  offset == nextIndex * chunkDataBytes else { throw ProtocolError.invalidChunk }
            let remaining = expectedByteCount - bytes.count
            let expectedSize = min(chunkDataBytes, remaining)
            guard data.count == expectedSize else { throw ProtocolError.invalidChunk }
            bytes.append(data); nextIndex += 1
            if nextIndex == expectedChunkCount,
               Data(SHA256.hash(data: bytes)) != expectedSHA256 { throw ProtocolError.digestMismatch }
        }

        func completeData() throws -> Data {
            guard nextIndex == expectedChunkCount, bytes.count == expectedByteCount else {
                throw ProtocolError.incompleteTransfer
            }
            return bytes
        }
    }

    private static func appendUInt32(_ value: UInt32, to data: inout Data) {
        data.append(contentsOf: [UInt8((value >> 24) & 0xff), UInt8((value >> 16) & 0xff),
                                 UInt8((value >> 8) & 0xff), UInt8(value & 0xff)])
    }

    private static func readUInt32(_ data: Data, at offset: Int) -> Int {
        (Int(data[offset]) << 24) | (Int(data[offset + 1]) << 16) |
        (Int(data[offset + 2]) << 8) | Int(data[offset + 3])
    }

    private static func readUInt64(_ data: Data, at offset: Int) -> UInt64 {
        (0..<8).reduce(UInt64(0)) { ($0 << 8) | UInt64(data[offset + $1]) }
    }
}
#endif
