#if KYRO_TV_PROGRAM_IDENTITY_HOST_CHECKS
import Foundation

@main
struct KyroTVProgramIdentityHostChecks {
    static var failures = 0
    static var passes = 0
    static func check(_ ok: Bool, _ name: String) {
        if ok { passes += 1 } else { failures += 1; print("FAIL \(name)") }
    }

    static func main() {
        func c(_ id: String, _ kind: TVCatalogCandidate.Kind, _ title: String, _ year: Int?) -> TVCatalogCandidate {
            .init(id: id, kind: kind, title: title, year: year, imageURL: URL(string: "https://image.example/\(id).jpg"))
        }
        func input(_ t: String, ep: String? = nil, cat: String? = nil, ids: [String: String] = [:]) -> TVProgramIdentityInput {
            .init(title: t, subtitle: nil, episode: ep, category: cat, externalIDs: ids)
        }
        let cat = [c("tmdb:1", .series, "Sesame Street", 1969), c("tmdb:2", .movie, "Heat", 1995),
                   c("tmdb:3", .movie, "Heat", 2013), c("tmdb:4", .series, "The Office", 2005),
                   c("tmdb:5", .movie, "Amélie", 2001)]
        func matched(_ v: TVProgramIdentityResolver.Verdict) -> String? {
            if case .match(let m, _) = v { return m.id } else { return nil }
        }
        check(matched(TVProgramIdentityResolver.resolve(input("Sesame Street", ep: "S50 E1"), candidates: cat)) == "tmdb:1", "episodic series")
        check(matched(TVProgramIdentityResolver.resolve(input("Sesame Street"), candidates: cat)) == nil, "bare title abstains")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat", cat: "Movie"), candidates: cat)) == nil, "two Heats ambiguous")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat (1995)", cat: "Movie"), candidates: cat)) == "tmdb:2", "year disambiguates")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat (1999)", cat: "Movie"), candidates: cat)) == nil, "year conflict")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat", cat: "Movie", ids: ["themoviedb.org": "3"]), candidates: cat)) == "tmdb:3", "feed id wins")
        check(matched(TVProgramIdentityResolver.resolve(input("Office Hours", ep: "S1 E1"), candidates: cat)) == nil, "no fuzzy title")
        check(matched(TVProgramIdentityResolver.resolve(input("office!", ep: "S1 E1"), candidates: cat)) == "tmdb:4", "leading article and punctuation are the only leniency")
        check(matched(TVProgramIdentityResolver.resolve(input("The Office", ep: "S1 E1"), candidates: cat)) == "tmdb:4", "article exact")
        check(matched(TVProgramIdentityResolver.resolve(input("Amelie", cat: "Film"), candidates: cat)) == "tmdb:5", "diacritics")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat", ep: "S1 E1"), candidates: cat)) == nil, "movie title with episode => type conflict")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat", cat: "Sports", ids: ["themoviedb.org": "3"]), candidates: cat)) == nil, "sports category abstains")
        check(matched(TVProgramIdentityResolver.resolve(input("Sesame Street", ep: "S1 E1"), candidates: [])) == nil, "empty catalog")
        func rt(_ id: String, _ title: String, _ r: Int) -> TVCatalogCandidate {
            .init(id: id, kind: .movie, title: title, year: nil, imageURL: nil, runtimeMinutes: r)
        }
        var slot = input("Casablanca"); slot.slotMinutes = 120
        check(matched(TVProgramIdentityResolver.resolve(slot, candidates: [rt("m:9", "Casablanca", 102)])) == "m:9", "runtime corroborates bare movie title")
        slot.slotMinutes = 30
        check(matched(TVProgramIdentityResolver.resolve(slot, candidates: [rt("m:9", "Casablanca", 102)])) == nil, "short slot rejects long movie")
        slot.slotMinutes = 300
        check(matched(TVProgramIdentityResolver.resolve(slot, candidates: [rt("m:9", "Casablanca", 102)])) == nil, "marathon slot is no corroboration")
        check(TVProgramArtworkPolicy.displayableCatalogURL(URL(string: "http://image.example/a.jpg"), source: .tmdb) == nil, "tmdb requires https")
        check(TVProgramArtworkPolicy.displayableCatalogURL(URL(string: "https://image.tmdb.org/a.jpg"), source: .tmdb) != nil, "tmdb https ok")
        check(TVProgramArtworkPolicy.displayableXMLTVIcon(URL(string: "https://image.example/a.jpg")) == nil, "xmltv icon gated")
        // A provider programme code or a catalog ID in <episode-num> is not episode evidence.
        let both = [c("tmdb:603", .movie, "The Matrix", 1999), c("tmdb:77", .series, "The Matrix", 2024)]
        for code in ["movie/603", "MV0001234", "603", "tt0133093"] {
            check(matched(TVProgramIdentityResolver.resolve(input("The Matrix", ep: code), candidates: both)) == nil, "episode-num \(code) is not episodic")
        }
        for label in ["S1 E10", "S01E10", "E4", "s2 e3"] {
            check(matched(TVProgramIdentityResolver.resolve(input("Sesame Street", ep: label), candidates: cat)) == "tmdb:1", "episode label \(label)")
        }
        // Feed IDs only select TMDB candidates, of the named type, and only when unique.
        let library = [c("lib:a:603", .movie, "The Matrix", nil), c("lib:b:9", .movie, "The Matrix", nil)]
        check(matched(TVProgramIdentityResolver.resolve(input("The Matrix", cat: "Movie", ids: ["themoviedb.org": "603"]), candidates: library)) == nil, "feed id never matches a library id suffix")
        let shared = [c("tmdb:603", .movie, "The Matrix", nil), c("tmdb:603", .series, "The Matrix", nil)]
        check(matched(TVProgramIdentityResolver.resolve(input("The Matrix", ids: ["themoviedb.org": "603"]), candidates: shared)) == nil, "bare id shared by movie and series abstains")
        let typed = TVProgramIdentityResolver.resolve(input("The Matrix", ids: ["themoviedb.org": "movie/603"]), candidates: shared)
        if case .match(let hit, _) = typed { check(hit.kind == .movie, "typed id picks the movie") } else { check(false, "typed id picks the movie") }
        check(matched(TVProgramIdentityResolver.resolve(input("The Matrix", ids: ["themoviedb.org": "series/999"]), candidates: shared)) == nil, "typed id that matches nothing abstains")
        KyroTVEPGArtworkHintHostChecks.run { check($0, $1) }
        print("PROGRAM IDENTITY: \(passes) checks passed, \(failures) failed")
        exit(failures == 0 ? 0 : 1)
    }
}
#endif
