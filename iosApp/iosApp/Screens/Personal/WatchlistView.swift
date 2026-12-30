import SwiftUI

/// Grid of items in the user's watchlist.
struct WatchlistView: View {
    let showsNavigationTitle: Bool
    let usesTVTopMenu: Bool
    var focusRequest: Int
    var isTopMenuFocused: Bool

    @State private var items: [KyroMediaItem] = []
    @State private var isLoading = false
    @State private var error: ErrorState?
    @State private var uiCustomization = UICustomizationPreferences.shared
    #if os(iOS)
    @State private var selectedSection: PersonalMediaSection = .movies
    #endif
    @Environment(AppRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var hSize

    #if os(tvOS)
    @FocusState private var focusedContentId: String?
    @State private var lastAppliedFocusRequest = 0
    #endif

    private var columns: [GridItem] {
        #if os(tvOS)
        return Array(
            repeating: GridItem(.flexible(), spacing: 40, alignment: .top),
            count: 8
        )
        #else
        AdaptiveColumns.posters(
            for: hSize,
            posterSize: uiCustomization.cardPresentation.posterSize
        )
        #endif
    }

    init(
        showsNavigationTitle: Bool = true,
        usesTVTopMenu: Bool = false,
        focusRequest: Int = 0,
        isTopMenuFocused: Bool = false
    ) {
        self.showsNavigationTitle = showsNavigationTitle
        self.usesTVTopMenu = usesTVTopMenu
        self.focusRequest = focusRequest
        self.isTopMenuFocused = isTopMenuFocused
    }

    var body: some View {
        Group {
            if !items.isEmpty {
                gridContent
            } else if let error {
                ErrorView(state: error, onRetry: { Task { await loadWatchlist() } })
            } else if isLoading {
                Color.clear
                #if os(tvOS)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .tvPageFocusOwner(
                        focusRequest: focusRequest,
                        isTopMenuFocused: isTopMenuFocused,
                        accessibilityLabel: "Loading watchlist"
                    )
                #endif
            } else {
                EmptyStateView(
                    icon: "bookmark",
                    title: "Watchlist is empty",
                    subtitle: "Tap the bookmark icon on any item to add it here"
                )
                #if os(tvOS)
                .tvPageFocusOwner(
                    focusRequest: focusRequest,
                    isTopMenuFocused: isTopMenuFocused,
                    accessibilityLabel: "Watchlist is empty"
                )
                #endif
            }
        }
        .kyroPageBackground()
        .modifier(PersonalListNavigationChrome(title: showsNavigationTitle ? "Watchlist" : nil))
        .task {
            await loadWatchlist()
        }
        .refreshable {
            await loadWatchlist()
        }
        #if os(tvOS)
        .onChange(of: items.map(\.id.rawValue)) { _, _ in applyFocusRequest(focusRequest) }
        #endif
    }

    @ViewBuilder
    private var gridContent: some View {
        #if os(tvOS)
        tvGridContent
        #elseif os(iOS)
        ScrollView {
            VStack(spacing: 16) {
                let visibleItems = filteredIOSItems
                IOSPersonalMediaSectionPicker(selection: $selectedSection)

                if visibleItems.isEmpty {
                    iosSelectedSectionEmptyState
                } else {
                    IOSPersonalMediaPosterLayout(items: visibleItems) { item, state in
                        guard !state.inWatchlist else { return }
                        withAnimation {
                            items.removeAll { $0.id == item.id }
                        }
                    }
                }
            }
            .padding(KyroLayout.padding)
        }
        .reportsPageChromeScroll()
        #else
        let coverAspect: MediaCardAspect =
            (!items.isEmpty && items.allSatisfy(\.isAudiobook)) ? .square : .poster
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(items) { item in
                    MediaCard(
                        title: item.title,
                        posterUrl: item.posterURLString,
                        thumbhash: item.posterThumbhash,
                        mediaType: item.mediaTypeKey,
                        year: item.year,
                        userState: item.userState,
                        overlayData: item.cardOverlayData,
                        action: {
                            router.navigate(to: .itemDetail(contentId: item.id.rawValue))
                        },
                        playAction: playAction(for: item),
                        contentId: item.id.rawValue,
                        aspect: coverAspect,
                        onUserStateChanged: { state in
                            guard !state.inWatchlist else { return }
                            withAnimation {
                                items.removeAll { $0.id == item.id }
                            }
                        }
                    )
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(KyroLayout.padding)
        }
        .reportsPageChromeScroll()
        #endif
    }

    #if os(tvOS)
    private var tvGridContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 40) {
                let coverAspect: MediaCardAspect =
                    (!items.isEmpty && items.allSatisfy(\.isAudiobook)) ? .square : .poster
                if usesTVTopMenu {
                    Text("Watchlist")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(Color.kyroOnSurface)
                }

                LazyVGrid(columns: columns, alignment: .leading, spacing: 60) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        MediaCard(
                            title: item.title,
                            posterUrl: item.posterURLString,
                            thumbhash: item.posterThumbhash,
                            mediaType: item.mediaTypeKey,
                            year: item.year,
                            userState: item.userState,
                            overlayData: item.cardOverlayData,
                            action: {
                                router.navigate(to: .itemDetail(contentId: item.id.rawValue))
                            },
                            playAction: playAction(for: item),
                            focusedItemId: $focusedContentId,
                            contentId: item.id.rawValue,
                            aspect: coverAspect,
                            cardWidthOverride: tvCardWidthOverride,
                            onUserStateChanged: { state in
                                guard !state.inWatchlist else { return }
                                withAnimation(.easeInOut(duration: KyroLayout.normalDuration)) {
                                    items.removeAll { $0.id == item.id }
                                }
                            }
                        )
                        .frame(maxWidth: .infinity)
                    }
                }
                .focusSection()
            }
            .padding(.horizontal, KyroLayout.safePadding)
            .padding(.top, usesTVTopMenu ? TVTopMenuLayout.contentTopInset : KyroLayout.smallPadding)
            .padding(.bottom, KyroLayout.safePadding)
        }
        .modifier(TVMenuEntryScroll(request: focusRequest, isTopMenuFocused: isTopMenuFocused, onReady: applyFocusRequest))
    }

    /// Keep the final poster width stable even when the global poster-size
    /// preference is changed—`MediaCard` applies that scale after overrides.
    /// Eight 176-point posters plus 40-point gaps fit the tvOS safe width.
    private var tvCardWidthOverride: CGFloat {
        KyroLayout.Skyline.densePosterCardWidth
            / uiCustomization.cardPresentation.posterSize.scale
    }

    private func applyFocusRequest(_ request: Int) {
        guard usesTVTopMenu,
              request > 0,
              request != lastAppliedFocusRequest,
              !isTopMenuFocused,
              let firstId = items.first?.id.rawValue else { return }
        lastAppliedFocusRequest = request
        focusedContentId = firstId
    }
    #elseif os(iOS)
    private var filteredIOSItems: [KyroMediaItem] {
        items.filter(selectedSection.includes)
    }

    private var iosSelectedSectionEmptyState: some View {
        ContentUnavailableView(
            "No Watchlist \(selectedSection.rawValue)",
            systemImage: selectedSection == .movies ? "film" : "tv",
            description: Text("Add titles from a detail page and they will appear here.")
        )
        .frame(maxWidth: .infinity, minHeight: 360)
    }
    #endif

    private func playAction(for item: KyroMediaItem) -> (() -> Void)? {
        #if os(tvOS)
        guard item.isDirectlyPlayable else { return nil }
        return {
            router.presentPlayer(
                contentId: item.id.rawValue,
                posterURL: item.posterURL?.absoluteString,
                backdropURL: item.backdropURLString
            )
        }
        #else
        return nil
        #endif
    }

    private func loadWatchlist() async {
        if items.isEmpty,
           let cached: [KyroMediaItem] = ResponseCache.shared.get(CacheKey.watchlist) {
            items = cached
        }
        if items.isEmpty {
            isLoading = true
        }
        error = nil
        do {
            let loaded = try await MediaServerGate.watchlistItems()
            ResponseCache.shared.set(loaded, for: CacheKey.watchlist)
            items = loaded
        } catch let err {
            if items.isEmpty {
                self.error = ErrorState(err)
            }
        }
        isLoading = false
    }
}
