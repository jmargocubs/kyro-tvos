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
        let cat = [c("tmdb:tv:1", .series, "Sesame Street", 1969), c("tmdb:m:2", .movie, "Heat", 1995),
                   c("tmdb:m:3", .movie, "Heat", 2013), c("tmdb:tv:4", .series, "The Office", 2005),
                   c("tmdb:m:5", .movie, "Amélie", 2001)]
        func matched(_ v: TVProgramIdentityResolver.Verdict) -> String? {
            if case .match(let m, _) = v { return m.id } else { return nil }
        }
        check(matched(TVProgramIdentityResolver.resolve(input("Sesame Street", ep: "S50 E1"), candidates: cat)) == "tmdb:tv:1", "episodic series")
        check(matched(TVProgramIdentityResolver.resolve(input("Sesame Street"), candidates: cat)) == nil, "bare title abstains")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat", cat: "Movie"), candidates: cat)) == nil, "two Heats ambiguous")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat (1995)", cat: "Movie"), candidates: cat)) == "tmdb:m:2", "year disambiguates")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat (1999)", cat: "Movie"), candidates: cat)) == nil, "year conflict")
        check(matched(TVProgramIdentityResolver.resolve(input("Heat", cat: "Movie", ids: ["themoviedb.org": "3"]), candidates: cat)) == "tmdb:m:3", "feed id wins")
        check(matched(TVProgramIdentityResolver.resolve(input("Office Hours", ep: "S1 E1"), candidates: cat)) == nil, "no fuzzy title")
        check(matched(TVProgramIdentityResolver.resolve(input("office!", ep: "S1 E1"), candidates: cat)) == "tmdb:tv:4", "leading article and punctuation are the only leniency")
        check(matched(TVProgramIdentityResolver.resolve(input("The Office", ep: "S1 E1"), candidates: cat)) == "tmdb:tv:4", "article exact")
        check(matched(TVProgramIdentityResolver.resolve(input("Amelie", cat: "Film"), candidates: cat)) == "tmdb:m:5", "diacritics")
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
        print("PROGRAM IDENTITY: \(passes) checks passed, \(failures) failed")
        exit(failures == 0 ? 0 : 1)
    }
}
