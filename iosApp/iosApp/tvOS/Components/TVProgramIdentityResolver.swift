#if os(tvOS) || KYRO_STANDALONE_TESTS
import Foundation

/// Rights gate for programme artwork (owner accepted the hybrid approach, Dec 16):
/// - Library artwork: the owner's own Silo server artwork, already shown across the app.
/// - TMDB images: through the owner's Silo server (its TMDB credentials, the same Requests
///   search the app already uses). TMDB's API terms require the attribution notice, which the
///   app already carries in Settings > Acknowledgements, and the hero shows a TMDB credit line.
/// - XMLTV `<icon>` URLs carry no per-feed licence and may be a channel logo: never displayed.
enum TVProgramArtworkPolicy {
    static let libraryArtworkPermitted = true
    static let tmdbArtworkPermitted = true
    static let xmltvIconsPermitted = false

    static func displayableCatalogURL(_ url: URL?, source: TVProgramArtworkSource) -> URL? {
        switch source {
        case .library: return libraryArtworkPermitted ? secureOrServer(url) : nil
        case .tmdb: return tmdbArtworkPermitted ? secure(url) : nil
        }
    }

    private static func secureOrServer(_ url: URL?) -> URL? {
        guard let url, let scheme = url.scheme?.lowercased(), ["https", "http"].contains(scheme), url.host != nil else { return nil }
        return url
    }

    static func displayableXMLTVIcon(_ url: URL?) -> URL? {
        xmltvIconsPermitted ? secure(url) : nil
    }

    private static func secure(_ url: URL?) -> URL? {
        guard let url, url.scheme?.lowercased() == "https", url.host != nil else { return nil }
        return url
    }
}

enum TVProgramArtworkSource: Equatable, Sendable { case library, tmdb }

struct TVProgramIdentityInput: Equatable {
    var title: String
    var subtitle: String?
    var episode: String?
    var category: String?
    /// Lower-cased XMLTV system -> id (`themoviedb.org`, `imdb.com`, `thetvdb.com`).
    var externalIDs: [String: String] = [:]
    /// Length of the airing slot, for corroborating a movie's runtime.
    var slotMinutes: Int?
}

struct TVCatalogCandidate: Equatable {
    enum Kind { case movie, series }
    let id: String
    let kind: Kind
    let title: String
    let year: Int?
    let imageURL: URL?
    var runtimeMinutes: Int? = nil
}

/// Conservative guide-programme to catalog resolver: exact normalized title, compatible type,
/// compatible year, no ambiguity. Anything else abstains. It performs no I/O.
enum TVProgramIdentityResolver {
    enum Verdict: Equatable {
        case match(TVCatalogCandidate, basis: String)
        case abstain(String)
    }

    /// Cheap pre-check so ineligible programmes never cause a network lookup.
    static func isCatalogEligible(_ input: TVProgramIdentityInput) -> Bool {
        let category = fold(input.category ?? "")
        return !["sport", "news", "live", "weather", "shopping"].contains(where: category.contains)
            && !normalize(stripYear(input.title).0).isEmpty
    }

    static func resolve(_ input: TVProgramIdentityInput, candidates: [TVCatalogCandidate]) -> Verdict {
        let category = fold(input.category ?? "")
        // Linear events and live shows have no catalog entry; a same-name title would be wrong.
        if ["sport", "news", "live", "weather", "shopping"].contains(where: category.contains) {
            return .abstain("category not catalog-backed")
        }
        let (rawTitle, titleYear) = stripYear(input.title)
        let title = normalize(rawTitle)
        guard !title.isEmpty else { return .abstain("empty title") }

        let isEpisodic = isEpisodeLabel(input.episode)
        let looksMovie = category.contains("movie") || category.contains("film")
        var pool = candidates.filter { normalize($0.title) == title }
        guard !pool.isEmpty else { return .abstain("no exact title") }

        if isEpisodic { pool = pool.filter { $0.kind == .series } }
        else if looksMovie { pool = pool.filter { $0.kind == .movie } }
        guard !pool.isEmpty else { return .abstain("type conflict") }

        if let titleYear {
            pool = pool.filter { $0.year == nil || $0.year == titleYear }
            guard !pool.isEmpty else { return .abstain("year conflict") }
        }

        if input.slotMinutes != nil {
            // A movie whose known runtime clearly exceeds the slot is a different programme.
            let fitting = pool.filter { c in
                guard c.kind == .movie, let r = c.runtimeMinutes, r > 0, let slot = input.slotMinutes else { return true }
                return slot >= r - 10
            }
            guard !fitting.isEmpty else { return .abstain("runtime conflict") }
            pool = fitting
        }
        if let feedID = input.externalIDs["themoviedb.org"].flatMap(tmdbReference) {
            // Only TMDB candidates carry TMDB IDs. Movie and series IDs share numbers, so a bare
            // number that fits both is still ambiguous.
            let tmdbPool = pool.filter { $0.id.hasPrefix("tmdb:") }
            let hits = tmdbPool.filter { $0.id == "tmdb:\(feedID.id)" && (feedID.kind == nil || $0.kind == feedID.kind) }
            if hits.count == 1, let hit = hits.first { return .match(hit, basis: "feed id + exact title") }
            if !tmdbPool.isEmpty { return .abstain("feed id does not single out a candidate") }
        }
        if pool.count == 1, let only = pool.first {
            // A bare title with no type or year evidence is the weakest case; require one signal.
            let runtimeFits: Bool = {
                guard only.kind == .movie, let r = only.runtimeMinutes, r > 0, let slot = input.slotMinutes else { return false }
                return slot >= r - 10 && Double(slot) <= Double(r) * 1.75 + 15
            }()
            guard isEpisodic || looksMovie || titleYear != nil || runtimeFits else {
                return .abstain("no corroborating signal")
            }
            return .match(only, basis: "exact title + type/year")
        }
        return .abstain("ambiguous: \(pool.count) candidates")
    }

    /// True only for season/episode text such as `S1 E10` or `E4`. Feeds also put catalog IDs and
    /// provider programme codes in `<episode-num>`, which say nothing about movie versus series.
    static func isEpisodeLabel(_ text: String?) -> Bool {
        guard let text else { return false }
        return text.trimmingCharacters(in: .whitespaces)
            .range(of: #"^(?i)(s\d{1,4}\s*)?e\d{1,5}$"#, options: .regularExpression) != nil
    }

    /// `movie/603`, `series/1399`, `tv/1399` or a bare `603`.
    static func tmdbReference(_ value: String) -> (id: String, kind: TVCatalogCandidate.Kind?)? {
        let parts = value.lowercased().split(separator: "/").map(String.init)
        guard let id = parts.last, !id.isEmpty, id.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        switch (parts.count, parts.first) {
        case (1, _): return (id, nil)
        case (2, "movie"): return (id, .movie)
        case (2, "series"), (2, "tv"): return (id, .series)
        default: return nil
        }
    }

    static func normalize(_ text: String) -> String {
        var words = fold(text).split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        if words.first == "the" || words.first == "a" { words.removeFirst() }
        return words.joined(separator: " ")
    }

    private static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
    }

    private static func stripYear(_ title: String) -> (String, Int?) {
        guard let open = title.lastIndex(of: "("), let close = title.lastIndex(of: ")"), open < close,
              let year = Int(title[title.index(after: open)..<close]), (1900...2100).contains(year) else {
            return (title, nil)
        }
        return (String(title[..<open]), year)
    }
}
#endif
