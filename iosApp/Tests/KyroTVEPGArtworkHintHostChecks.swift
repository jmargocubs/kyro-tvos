#if KYRO_TV_PROGRAM_IDENTITY_HOST_CHECKS
import Foundation

/// Old-store / new-store checks for the Apple TV artwork-hint sidecar, against real files.
enum KyroTVEPGArtworkHintHostChecks {
    static func run(_ check: (Bool, String) -> Void) {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("kyro-hints-\(UUID().uuidString)", isDirectory: true)
        defer { try? fm.removeItem(at: root) }
        let dir = root.appendingPathComponent("hints", isDirectory: true)
        let id = UUID(), other = UUID()
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let ids = ["themoviedb.org": "movie/603"]
        func read(_ store: TVEPGArtworkHintStore, _ provider: UUID, title: String = "The Matrix",
                  at date: Date = start) -> [String: String] {
            store.externalIDs(providerID: provider, channelKey: "hbo.us", start: date, title: title)
        }
        func programme(_ values: [String: String]) -> TVEPGArtworkHintStore.Programme {
            .init(channelKey: "HBO.us", start: start, title: "The Matrix", externalIDs: values)
        }
        let file = dir.appendingPathComponent("\(id.uuidString).json")

        check(read(.init(directory: dir), id).isEmpty, "install from an older build: no directory, no hints")
        check(!fm.fileExists(atPath: dir.path), "reading creates nothing")

        let writer = TVEPGArtworkHintStore(directory: dir)
        writer.replace([programme(ids)], providerID: id, fetchedAt: start)
        check(read(.init(directory: dir), id) == ids, "hints survive a relaunch")
        check(read(writer, other).isEmpty, "hints are provider scoped")
        check(read(writer, id, title: "Something Else").isEmpty, "a retitled slot drops its hint")
        check(read(writer, id, at: start.addingTimeInterval(3600)).isEmpty, "a moved slot drops its hint")

        try? Data(#"{"version":999,"source":"xmltv","fetchedAt":0,"entries":{}}"#.utf8).write(to: file)
        check(read(.init(directory: dir), id).isEmpty, "a newer file version is ignored")
        try? Data("not json".utf8).write(to: file)
        check(read(.init(directory: dir), id).isEmpty, "a corrupt file is ignored")

        let guide = root.appendingPathComponent("\(id.uuidString).v2.epgcache")
        let bytes = Data([1, 2, 3, 4])
        try? bytes.write(to: guide)
        writer.replace([programme(ids)], providerID: id, fetchedAt: start)
        check((try? Data(contentsOf: guide)) == bytes, "the existing guide cache is untouched by a write")

        writer.replace([programme([:])], providerID: id, fetchedAt: start)
        check(!fm.fileExists(atPath: file.path), "a feed without IDs clears the old file")

        writer.replace([programme(["imdb.com": String(repeating: "x", count: 500)])], providerID: id, fetchedAt: start)
        check(!fm.fileExists(atPath: file.path), "oversized values are not stored")

        writer.replace([programme(ids)], providerID: id, fetchedAt: start)
        writer.remove(providerID: id)
        check(!fm.fileExists(atPath: file.path) && read(writer, id).isEmpty, "removing a provider removes its hints")
    }
}
#endif
