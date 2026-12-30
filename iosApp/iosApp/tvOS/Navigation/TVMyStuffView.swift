#if os(tvOS)
import SwiftUI

/// Where My Stuff can take the viewer.
enum TVMyStuffDestination: Hashable {
    case watchlist, favorites, collections, history, forYou, calendar, requests, audiobooks
    /// Friends' public Letterboxd activity (Marquee Experimental 4). Always offered: it is also where
    /// Letterboxd is set up.
    case letterboxd
    case item(String)

    /// The sections offered, in order. Destinations the profile cannot use are left out.
    static func sections(showsRequests: Bool, showsAudiobooks: Bool) -> [TVMyStuffDestination] {
        [.watchlist, .favorites, .collections, .history, .letterboxd, .forYou, .calendar]
            + (showsRequests ? [.requests] : [])
            + (showsAudiobooks ? [.audiobooks] : [])
    }

    var title: String {
        switch self {
        case .watchlist: "Watchlist"
        case .favorites: "Favorites"
        case .collections: "Collections"
        case .history: "History"
        case .forYou: "For You"
        case .calendar: "Calendar"
        case .requests: "Requests"
        case .audiobooks: "Audiobooks"
        case .letterboxd: "Letterboxd"
        case .item: ""
        }
    }
}

/// The viewer's own shelves: what they saved, loved and recently watched, with the other personal
/// pages one press away. Everything shown comes from the profile's lists; an empty list has no
/// shelf.
///
/// Focus is a native graph: one section row, then one rail per list. The section row is always
/// present, so the page never loses its focus owner while lists load.
struct TVMyStuffView: View {
    let showsAudiobooks: Bool
    let focusRequest: Int
    /// A page pushed from here has popped; the control that opened it takes focus back.
    let returnFocusRequest: Int
    let isTopMenuFocused: Bool
    let open: (TVMyStuffDestination) -> Void

    @State private var shelves: [Shelf] = TVMyStuffView.cachedShelves()
    @State private var isLoading = false
    @State private var loadFailed = false
    @State private var lastFocused: String?
    @FocusState private var focus: String?

    /// Display row for a My Stuff shelf card (Kyro personal lists + Browse history).
    struct ShelfItem: Identifiable, Equatable {
        let contentId: String
        let title: String
        let posterUrl: String
        let posterThumbhash: String?
        let mediaType: String
        let year: Int?
        let userState: MediaItemUserState?
        let episodeWatchState: EpisodeWatchState?
        let imageIsEpisodeStill: Bool?

        var id: String { contentId }

        init(_ item: KyroMediaItem) {
            contentId = item.id.rawValue
            title = item.title
            posterUrl = item.posterURLString
            posterThumbhash = item.posterThumbhash
            mediaType = item.mediaTypeKey
            year = item.year
            userState = item.userState
            episodeWatchState = nil
            imageIsEpisodeStill = nil
        }

        init(_ item: BrowseItem) {
            contentId = item.contentId
            title = item.title
            posterUrl = item.posterUrl ?? ""
            posterThumbhash = item.posterThumbhash
            mediaType = item.type
            year = item.year
            userState = item.userState
            episodeWatchState = item.isEpisodeItem ? EpisodeWatchState(browseItem: item) : nil
            imageIsEpisodeStill = item.posterIsEpisodeStill
        }
    }

    struct Shelf: Identifiable, Equatable {
        let destination: TVMyStuffDestination
        let items: [ShelfItem]
        var id: String { destination.title }
        var title: String { destination == .history ? "Recently Watched" : destination.title }

        static func == (lhs: Shelf, rhs: Shelf) -> Bool {
            lhs.destination == rhs.destination
                && lhs.items.map(\.contentId) == rhs.items.map(\.contentId)
                && lhs.items.map(\.userState) == rhs.items.map(\.userState)
        }
    }

    private static let shelfLimit = 24
    private static let cardWidth: CGFloat = 220

    private var sections: [TVMyStuffDestination] {
        TVMyStuffDestination.sections(showsRequests: RequestsFeatureStore.shared.isEnabled,
                                      showsAudiobooks: showsAudiobooks)
    }

    private var entryTarget: String { sectionID(.watchlist) }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 44) {
                Text("My Stuff")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(Color.kyroOnSurface)
                sectionRow
                if shelves.isEmpty {
                    status
                } else {
                    ForEach(shelves) { shelf in rail(shelf) }
                }
            }
            .padding(.horizontal, TVScreenLayout.pageHorizontalInset)
            .padding(.top, TVTopMenuLayout.contentTopInset)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .tvEdgeToEdgeScroll(topRoom: 0)
        .modifier(TVMenuEntryScroll(request: focusRequest, isTopMenuFocused: isTopMenuFocused) { _ in
            guard !isTopMenuFocused else { return }
            focus = entryTarget
        })
        .background { TVKyroAmbientBackdrop() }
        .tvObserveFocus("MyStuff", value: focus)
        .onChange(of: focus) { _, value in
            if let value { lastFocused = value }
        }
        .onChange(of: returnFocusRequest) { _, _ in restoreFocus() }
        .task { await load() }
    }

    // MARK: Sections

    private var sectionRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 18) {
                ForEach(sections, id: \.self) { section in
                    Button(section.title) { open(section) }
                        .buttonStyle(TVKyroChipStyle(fontSize: 29, minHeight: 66, horizontalPadding: 32))
                        .focused($focus, equals: sectionID(section))
                }
            }
            .padding(.vertical, 8)
        }
        .scrollClipDisabled()
        .defaultFocus($focus, entryTarget, priority: .userInitiated)
        .focusSection()
    }

    @ViewBuilder
    private var status: some View {
        if isLoading {
            ProgressView().frame(maxWidth: .infinity, minHeight: 360)
        } else {
            EmptyStateView(
                icon: loadFailed ? "wifi.exclamationmark" : "bookmark",
                title: loadFailed ? "Your lists couldn’t be loaded" : "Nothing saved yet",
                subtitle: loadFailed
                    ? "Check the server connection, then open My Stuff again."
                    : "Add a movie or series to your Watchlist or Favorites and it appears here."
            )
            .frame(minHeight: 360)
        }
    }

    // MARK: Shelves

    private func rail(_ shelf: Shelf) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(shelf.title)
                .font(.kyroHeadline)
                .foregroundStyle(Color.kyroOnSurface)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 40) {
                    ForEach(shelf.items) { item in
                        TVMediaCard(
                            title: item.title,
                            posterUrl: item.posterUrl,
                            posterThumbhash: item.posterThumbhash,
                            episodeWatchState: item.episodeWatchState,
                            imageIsEpisodeStill: item.imageIsEpisodeStill,
                            mediaType: item.mediaType,
                            year: item.year,
                            userState: item.userState,
                            action: { open(.item(item.contentId)) },
                            cardWidth: Self.cardWidth,
                            focusBinding: $focus,
                            focusContentId: itemID(shelf, item),
                            contentId: item.contentId
                        )
                    }
                }
                .padding(.vertical, 18)
            }
            .scrollClipDisabled()
            .tvDefaultFocus(shelf.items.first.map { itemID(shelf, $0) }, in: $focus)
            .focusSection()
        }
    }

    // MARK: Focus

    private func sectionID(_ section: TVMyStuffDestination) -> String { "section." + section.title }
    private func itemID(_ shelf: Shelf, _ item: ShelfItem) -> String { shelf.id + "." + item.contentId }

    private func restoreFocus() {
        guard !isTopMenuFocused, let lastFocused else { return }
        let stillShown = sections.contains { sectionID($0) == lastFocused }
            || shelves.contains { shelf in shelf.items.contains { itemID(shelf, $0) == lastFocused } }
        focus = stillShown ? lastFocused : entryTarget
    }

    // MARK: Data

    private static func shelf(_ destination: TVMyStuffDestination, _ items: [ShelfItem]?) -> Shelf? {
        guard let items, !items.isEmpty else { return nil }
        return Shelf(destination: destination, items: Array(items.prefix(shelfLimit)))
    }

    private static func shelf(_ destination: TVMyStuffDestination, kyro items: [KyroMediaItem]?) -> Shelf? {
        shelf(destination, items?.map(ShelfItem.init))
    }

    private static func shelf(_ destination: TVMyStuffDestination, _ response: CatalogResponse?) -> Shelf? {
        shelf(destination, response?.items.map(ShelfItem.init))
    }

    /// The lists other pages already cached, so the shelves appear with the page.
    private static func cachedShelves() -> [Shelf] {
        let watchlist: [KyroMediaItem]? = ResponseCache.shared.get(CacheKey.watchlist)
        let favorites: [KyroMediaItem]? = ResponseCache.shared.get(CacheKey.favorites)
        let history: CatalogResponse? = ResponseCache.shared.get(CacheKey.history)
        return [shelf(.watchlist, kyro: watchlist),
                shelf(.favorites, kyro: favorites),
                shelf(.history, history)].compactMap { $0 }
    }

    private func load() async {
        isLoading = shelves.isEmpty
        async let watchlist = try? MediaServerGate.watchlistItems()
        async let favorites = try? MediaServerGate.favoriteItems()
        async let history = try? MediaServerGate.catalogPage(.history(limit: 60)).response
        let (saved, loved, watched) = await (watchlist, favorites, history)
        guard !Task.isCancelled else { return }
        if let saved {
            ResponseCache.shared.set(saved, for: CacheKey.watchlist)
        }
        if let loved {
            ResponseCache.shared.set(loved, for: CacheKey.favorites)
        }
        if let watched { ResponseCache.shared.set(watched, for: CacheKey.history) }
        loadFailed = saved == nil && loved == nil && watched == nil
        isLoading = false
        // A failed list keeps its cached shelf.
        let refreshed = Self.cachedShelves()
        if refreshed != shelves { shelves = refreshed }
    }
}
#endif
