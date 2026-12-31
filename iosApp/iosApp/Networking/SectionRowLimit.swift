import Foundation

/// Home and library rows show at most `cards` cards. tvOS does not send
/// `item_limit` or run iOS's response-capping pass; this constant still
/// drives Continue Watching "shows whole section" heuristics on `KyroHomeRow`.
enum SectionRowLimit {
    static let cards = 20
}
