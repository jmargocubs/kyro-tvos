import Foundation

/// The app's custom URL scheme (`kyro://`), shared with deep links, Top Shelf,
/// Live Activities, and server-generated links that open Kyro X.
///
/// Silo servers are self-hosted on arbitrary domains, so universal links cannot
/// reach the app; `kyro://` is the route that works for every deployment. Links
/// that name a server carry it as a `server` query item.
///
/// Builds before the rename emitted `continuum://` / `silo://`, and the system
/// may still hold such links (Top Shelf items, delivered notifications, Live
/// Activities), so those schemes stay accepted as aliases when
/// ``AppEdition/inheritsLegacyData`` is true.
///
/// Prefer ``KyroURLScheme`` at new call sites. ``SiloURLScheme`` remains a
/// typealias so existing references compile during the standalone migration.
enum KyroURLScheme {
    static let current = AppEdition.current.urlScheme
    static let legacy = "silo"

    static func isAppURL(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased() else { return false }
        return scheme == current || (AppEdition.current.inheritsLegacyData && scheme == legacy)
    }
}

typealias SiloURLScheme = KyroURLScheme
