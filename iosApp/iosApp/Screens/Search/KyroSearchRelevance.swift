import Foundation

struct KyroSearchRevision {
    private var value = 0
    mutating func advance() -> Int { value &+= 1; return value }
    func contains(_ token: Int) -> Bool { value == token }
}

/// How well a title matches what was typed. Search lists an exact or strong match first whatever
/// kind of thing it is, so a podcast's own name is not buried under loosely related movies.
enum KyroSearchMatch: Int, Comparable, Sendable {
    case none, metadata, fuzzy, partial, alternate, allWords, word, prefix, exact

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    /// Worth a place in Top Results.
    var isStrong: Bool { self >= .word }

    init(_ title: String, _ term: String) { self.init(title, normalized: Self.normalize(term)) }

    /// For scoring many titles against one query already passed through `normalize`.
    init(_ title: String, normalized term: String) {
        let title = Self.normalize(title)
        if term.isEmpty || title.isEmpty {
            self = .none
        } else if title == term {
            self = .exact
        } else if title.hasPrefix(term + " ") {
            self = .prefix
        } else if " \(title) ".contains(" \(term) ") {
            self = .word
        } else {
            let wanted = term.split(separator: " ")
            let words = title.split(separator: " ")
            if wanted.count > 1, Set(wanted).isSubset(of: Set(words)) {
                self = .allWords
            } else if let last = wanted.last, last.count >= 3,
                      wanted.dropLast().allSatisfy(words.contains),
                      words.contains(where: { $0.hasPrefix(last) }) {
                self = .partial
            } else if wanted.count <= 8,
                      wanted.filter({ !words.contains($0) }).count == 1,
                      let missing = wanted.first(where: { !words.contains($0) }), (5...30).contains(missing.count),
                      words.contains(where: { Self.oneTypo(missing, $0) }) {
                self = .fuzzy
            } else {
                self = .none
            }
        }
    }

    /// One insertion, deletion, substitution or adjacent transposition. A
    /// typo never licenses a short word or a missing second query term.
    private static func oneTypo(_ lhs: Substring, _ rhs: Substring) -> Bool {
        guard abs(lhs.count - rhs.count) <= 1, lhs.first == rhs.first else { return false }
        let a = Array(lhs), b = Array(rhs)
        if a.count == b.count {
            let different = a.indices.filter { a[$0] != b[$0] }
            if different.count == 1 { return true }
            guard different.count == 2 else { return false }
            let i = different[0], j = different[1]
            return j == i + 1 && a[i] == b[j] && a[j] == b[i]
        }
        let (shorter, longer) = a.count < b.count ? (a, b) : (b, a)
        let mismatch = shorter.indices.first { shorter[$0] != longer[$0] } ?? shorter.count
        return shorter.dropFirst(mismatch).elementsEqual(longer.dropFirst(mismatch + 1))
    }

    static func relevance(title: String, alternateTitles: [String] = [], metadata: [String] = [],
                          normalized term: String) -> Self {
        let primary = Self(title, normalized: term)
        if primary >= .allWords { return primary }
        if best(alternateTitles, normalized: term) >= .partial { return .alternate }
        if primary != .none { return primary }
        guard !term.isEmpty else { return .none }
        // Metadata requires the whole phrase or all whole query words.
        // Never use substring or fuzzy matching in descriptions or names.
        for field in metadata {
            let value = normalize(field)
            if " \(value) ".contains(" \(term) ") || Set(term.split(separator: " ")).isSubset(of: Set(value.split(separator: " "))) {
                return .metadata
            }
        }
        return .none
    }

    /// Letters and digits only, without accents, case, punctuation or a leading article.
    static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "'", with: "").replacingOccurrences(of: "\u{2019}", with: "")
            .replacingOccurrences(of: "&", with: " and ")
        var words = folded.split { !$0.isLetter && !$0.isNumber }
        if words.count > 1, words[0] == "the" { words.removeFirst() }
        return words.joined(separator: " ")
    }

    static func best(_ titles: some Sequence<String>, normalized term: String) -> Self {
        titles.reduce(.none) { max($0, Self($1, normalized: term)) }
    }
}

extension Sequence {
    /// Best matches first; equal ones keep the order the source gave them.
    func rankedByMatch(_ term: String, title: (Element) -> String) -> [Element] {
        let term = KyroSearchMatch.normalize(term)
        return rankedByRelevance { KyroSearchMatch(title($0), normalized: term) }
    }

    func rankedByRelevance(_ match: (Element) -> KyroSearchMatch) -> [Element] {
        var groups: [KyroSearchMatch: [Element]] = [:]
        for element in self {
            let rank = match(element)
            if rank != .none { groups[rank, default: []].append(element) }
        }
        return groups.sorted { $0.key > $1.key }.flatMap(\.value)
    }
}
