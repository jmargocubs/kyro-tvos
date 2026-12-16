#if os(tvOS) || KYRO_STANDALONE_TESTS
import Foundation

/// Apple TV sidecar for the catalog IDs an XMLTV feed supplies with a programme.
///
/// The guide's own caches (`.epgcache` v1/v2 and the internal SQLite store) are shared with iOS and
/// are not changed. This file is additive: a build without it ignores the directory, and a missing,
/// unreadable or newer-versioned file reads as "no hints". Icon URLs are deliberately not stored:
/// IPTV feeds often put account credentials in them, and they are not displayable anyway.
final class TVEPGArtworkHintStore: @unchecked Sendable {
    static let shared = TVEPGArtworkHintStore(
        directory: (FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory)
            .appendingPathComponent("LiveTVGuideArtworkHints", isDirectory: true))

    static let version = 1
    static let maximumEntries = 20_000
    static let maximumValueLength = 64

    struct Programme {
        let channelKey: String
        let start: Date
        let title: String
        let externalIDs: [String: String]
    }

    private struct File: Codable {
        let version: Int
        /// Provenance: every ID here came from this provider's XMLTV feed as fetched at this time.
        let source: String
        let fetchedAt: Date
        let entries: [String: Entry]
    }

    private struct Entry: Codable {
        let title: String
        let ids: [String: String]
    }

    private let directory: URL
    private let lock = NSLock()
    private var loaded: [UUID: [String: Entry]] = [:]

    init(directory: URL) { self.directory = directory }

    /// Replaces one provider's hints with those of a completed feed parse.
    func replace(_ programmes: [Programme], providerID: UUID, fetchedAt: Date) {
        var entries: [String: Entry] = [:]
        for programme in programmes where !programme.externalIDs.isEmpty {
            guard entries.count < Self.maximumEntries else { break }
            let ids = programme.externalIDs.filter { $0.value.count <= Self.maximumValueLength }
            guard !ids.isEmpty else { continue }
            entries[Self.key(programme.channelKey, programme.start)] = Entry(title: programme.title, ids: ids)
        }
        lock.withLock {
            loaded[providerID] = entries
            let url = fileURL(providerID)
            guard !entries.isEmpty else {
                try? FileManager.default.removeItem(at: url)
                return
            }
            guard let data = try? JSONEncoder().encode(
                File(version: Self.version, source: "xmltv", fetchedAt: fetchedAt, entries: entries)) else { return }
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try? data.write(to: url, options: .atomic)
        }
    }

    /// IDs for the programme on `channelKey` starting at `start`, only while its title is unchanged.
    func externalIDs(providerID: UUID, channelKey: String, start: Date, title: String) -> [String: String] {
        lock.withLock {
            let entries: [String: Entry]
            if let cached = loaded[providerID] {
                entries = cached
            } else {
                entries = read(providerID)
                loaded[providerID] = entries
            }
            guard let entry = entries[Self.key(channelKey, start)], entry.title == title else { return [:] }
            return entry.ids
        }
    }

    func remove(providerID: UUID) {
        lock.withLock {
            loaded[providerID] = nil
            try? FileManager.default.removeItem(at: fileURL(providerID))
        }
    }

    private func read(_ providerID: UUID) -> [String: Entry] {
        guard let data = try? Data(contentsOf: fileURL(providerID)),
              let file = try? JSONDecoder().decode(File.self, from: data),
              file.version == Self.version else { return [:] }
        return file.entries
    }

    private func fileURL(_ providerID: UUID) -> URL {
        directory.appendingPathComponent("\(providerID.uuidString).json")
    }

    private static func key(_ channelKey: String, _ start: Date) -> String {
        "\(channelKey.lowercased())|\(Int64(start.timeIntervalSince1970.rounded()))"
    }
}
#endif
