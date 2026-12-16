#if os(tvOS) || KYRO_STANDALONE_TESTS
import Foundation

/// Rights gate for programme artwork. Both stay false until the owner confirms the basis:
/// - TMDB images need the TMDB attribution notice in the app and use under TMDB's API terms; the
///   app has no such notice today, and Silo's TMDB credentials belong to the owner's server.
/// - XMLTV `<icon>` URLs carry no per-feed licence and may be a channel logo rather than a still.
enum TVProgramArtworkPolicy {
    static let catalogArtworkPermitted = false
    static let xmltvIconsPermitted = false

    static func displayableCatalogURL(_ url: URL?) -> URL? {
        catalogArtworkPermitted ? secure(url) : nil
    }

    static func displayableXMLTVIcon(_ url: URL?) -> URL? {
        xmltvIconsPermitted ? secure(url) : nil
    }

    private static func secure(_ url: URL?) -> URL? {
        guard let url, url.scheme?.lowercased() == "https", url.host != nil else { return nil }
        return url
    }
}

struct TVProgramIdentityInput: Equatable {
    var title: String
    var subtitle: String?
    var episode: String?
    var category: String?
    /// Lower-cased XMLTV system -> id (`themoviedb.org`, `imdb.com`, `thetvdb.com`).
    var externalIDs: [String: String] = [:]
}

struct TVCatalogCandidate: Equatable {
    enum Kind { case movie, series }
    let id: String
    let kind: Kind
    let title: String
    let year: Int?
    let imageURL: URL?
}

/// Conservative guide-programme to catalog resolver: exact normalized title, compatible type,
/// compatible year, no ambiguity. Anything else abstains. It performs no I/O.
enum TVProgramIdentityResolver {
    enum Verdict: Equatable {
        case match(TVCatalogCandidate, basis: String)
        case abstain(String)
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

        let isEpisodic = input.episode?.isEmpty == false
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

        if let tmdb = input.externalIDs["themoviedb.org"],
           let hit = pool.first(where: { $0.id == tmdb || $0.id.hasSuffix(":\(tmdb)") }) {
            return .match(hit, basis: "feed id + exact title")
        }
        if pool.count == 1, let only = pool.first {
            // A bare title with no type or year evidence is the weakest case; require one signal.
            guard isEpisodic || looksMovie || titleYear != nil else { return .abstain("no corroborating signal") }
            return .match(only, basis: "exact title + type/year")
        }
        return .abstain("ambiguous: \(pool.count) candidates")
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
