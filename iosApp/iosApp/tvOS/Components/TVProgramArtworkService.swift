#if os(tvOS)
import Foundation
import Observation

/// What Home knows about a programme's artwork. `.none` is a remembered negative.
struct TVProgramArtwork: Equatable {
    let url: URL
    let source: TVProgramArtworkSource
}

/// Bounded, expiring, deduplicated programme-artwork lookups for Home's focused Live Now card.
/// Library first (the owner's Silo catalog), then TMDB through the same server for titles not in
/// the library. Only the resolver's exact, unambiguous matches are kept. Never blocks playback,
/// never touches IPTV providers, and a failed or offline lookup leaves the local fallback.
@MainActor @Observable
final class TVProgramArtworkService {
    static let shared = TVProgramArtworkService()

    static let maxEntries = 96
    static let positiveTTL: TimeInterval = 6 * 3600
    static let negativeTTL: TimeInterval = 30 * 60
    static let debounce: Duration = .milliseconds(350)

    /// Bumped whenever an entry lands, so Home re-reads focus artwork.
    private(set) var revision = 0

    private struct Entry { let artwork: TVProgramArtwork?; let storedAt: Date; let ttl: TimeInterval }
    @ObservationIgnored private var entries: [String: Entry] = [:]
    @ObservationIgnored private var inFlight: [String: (id: UUID, task: Task<Void, Never>)] = [:]
    /// Library matches depend on who is signed in (server and profile access rules), so every
    /// cache key carries that owner and another profile never reads this one's results.
    @ObservationIgnored private let scope: () -> String

    init(scope: @escaping () -> String = {
        "\(AuthService.shared.serverUrl)|\(AuthService.shared.profileId ?? "")"
    }) {
        self.scope = scope
    }

    /// Synchronous cache read. Nil means unknown, expired, or a remembered miss.
    func artwork(for program: LiveTVProgram?, now: Date = .now) -> TVProgramArtwork? {
        _ = revision
        guard let program, let entry = entries[key(program)],
              now.timeIntervalSince(entry.storedAt) < entry.ttl else { return nil }
        return entry.artwork
    }

    /// Starts (at most one) lookup for a focused programme after a short rest. Calling again for a
    /// different programme cancels the earlier wait; a lookup already on the wire is allowed to
    /// finish into the cache because a later focus return would want it.
    func request(for program: LiveTVProgram?, channelID: String, now: Date = .now) {
        guard let program else { return }
        let key = key(program)
        let owner = scope()
        if let entry = entries[key], now.timeIntervalSince(entry.storedAt) < entry.ttl { return }
        guard inFlight[key] == nil else { return }
        var input = Self.input(for: program)
        guard TVProgramIdentityResolver.isCatalogEligible(input) else {
            store(key: key, nil, now: now); return
        }
        let id = UUID()
        let providerID = UUID(uuidString: String(channelID.prefix(36)))
        inFlight[key] = (id, Task { [weak self] in
            defer {
                // A cancelled task may finish after its replacement started.
                if self?.inFlight[key]?.id == id { self?.inFlight[key] = nil }
            }
            do { try await Task.sleep(for: Self.debounce) } catch { return }
            if let providerID, let guideKey = EPGChannelKey.guideID(program.channelID) {
                input.externalIDs = await Task.detached(priority: .utility) {
                    TVEPGArtworkHintStore.shared.externalIDs(providerID: providerID, channelKey: guideKey,
                                                             start: program.startsAt, title: program.title)
                }.value
            }
            guard !Task.isCancelled else { return }
            let found = await Self.lookup(input)
            guard let self, !Task.isCancelled, self.scope() == owner else { return }
            self.store(key: key, found, now: Date())
        })
    }

    /// Drops waits for programmes that are no longer focused.
    func cancelPending(except program: LiveTVProgram?) {
        let keep = program.map { key($0) }
        for (key, flight) in inFlight where key != keep { flight.task.cancel(); inFlight[key] = nil }
    }

    func store(key: String, _ artwork: TVProgramArtwork?, now: Date) {
        entries = entries.filter { now.timeIntervalSince($0.value.storedAt) < $0.value.ttl }
        entries[key] = Entry(artwork: artwork, storedAt: now, ttl: artwork == nil ? Self.negativeTTL : Self.positiveTTL)
        if entries.count > Self.maxEntries {
            let keep = entries.sorted { $0.value.storedAt > $1.value.storedAt }.prefix(Self.maxEntries)
            entries = Dictionary(uniqueKeysWithValues: Array(keep))
        }
        revision += 1
    }

    var entryCount: Int { entries.count }

    func key(_ program: LiveTVProgram) -> String { "\(scope())|\(program.channelID)|\(program.title)|\(Int(program.startsAt.timeIntervalSince1970))" }

    static func input(for program: LiveTVProgram) -> TVProgramIdentityInput {
        TVProgramIdentityInput(title: program.title, subtitle: nil, episode: program.episode,
                               category: program.category,
                               slotMinutes: Int(program.endsAt.timeIntervalSince(program.startsAt) / 60))
    }

    // MARK: Lookup (network only through the existing Silo client)

    private static func lookup(_ input: TVProgramIdentityInput) async -> TVProgramArtwork? {
        let title = input.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard title.count >= 3 else { return nil }
        let api = MediaServerGate.silo
        if let page = try? await MediaServerGate.catalogPage(.search(title, type: nil, limit: 8)), !Task.isCancelled {
            let candidates = page.response.items.compactMap { item -> (TVCatalogCandidate, URL)? in
                guard item.type == "movie" || item.type == "series",
                      item.backdropIsEpisodeStill != true,
                      let raw = item.backdropUrl, let url = URL(string: raw) else { return nil }
                return (TVCatalogCandidate(id: item.contentId, kind: item.type == "movie" ? .movie : .series,
                                           title: item.title, year: item.year, imageURL: url,
                                           runtimeMinutes: item.runtime), url)
            }
            if case .match(let hit, _) = TVProgramIdentityResolver.resolve(input, candidates: candidates.map(\.0)),
               let url = TVProgramArtworkPolicy.displayableCatalogURL(hit.imageURL, source: .library) {
                return TVProgramArtwork(url: url, source: .library)
            }
        }
        guard !Task.isCancelled,
              let tmdb = try? await api.requestsSearch(query: title, mediaType: .all, page: 1) else { return nil }
        let candidates = tmdb.results.compactMap { r -> TVCatalogCandidate? in
            guard r.mediaType == .movie || r.mediaType == .series,
                  let raw = RequestImageURL.build(r.backdropPath, size: .backdrop), let url = URL(string: raw) else { return nil }
            return TVCatalogCandidate(id: "tmdb:\(r.tmdbId)", kind: r.mediaType == .movie ? .movie : .series,
                                      title: r.title, year: r.year, imageURL: url)
        }
        if case .match(let hit, _) = TVProgramIdentityResolver.resolve(input, candidates: candidates),
           let url = TVProgramArtworkPolicy.displayableCatalogURL(hit.imageURL, source: .tmdb) {
            return TVProgramArtwork(url: url, source: .tmdb)
        }
        return nil
    }
}
#endif
