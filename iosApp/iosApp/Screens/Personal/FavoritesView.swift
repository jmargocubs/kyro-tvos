import SwiftUI

/// Movies / TV Shows split for the saved-list screens (Favorites and
/// Watchlist on iOS, Favorites on tvOS).
enum PersonalMediaSection: String, CaseIterable, Identifiable {
    case movies = "Movies"
    case tvShows = "TV Shows"

    var id: Self { self }

    func includes(_ item: BrowseItem) -> Bool {
        includes(type: item.type)
    }

    func includes(_ item: KyroMediaItem) -> Bool {
        switch self {
        case .movies: return item.kind == .movie
        case .tvShows: return item.kind == .series || item.kind == .episode
        }
    }

    func includes(type: String) -> Bool {
        switch self {
        case .movies:
            return SiloMediaType.isMovieLibrary(type)
        case .tvShows:
            return SiloMediaType.isSeries(type)
                || type.trimmingCharacters(in: .whitespacesAndNewlines)
                    .localizedCaseInsensitiveCompare("episode") == .orderedSame
        }
    }
}

#if os(iOS)
/// Shared iPhone/iPad picker used by Favorites and Watchlist, so both
/// saved-list screens keep identical tabs.
struct IOSPersonalMediaSectionPicker: View {
    @Binding var selection: PersonalMediaSection

    var body: some View {
        Picker("Media type", selection: $selection) {
            ForEach(PersonalMediaSection.allCases) { section in
                Text(section.rawValue).tag(section)
            }
        }
        .pickerStyle(.segmented)
        .tint(.white)
        .accessibilityLabel("Saved media type")
    }
}

/// Saved titles use a three-column poster grid on iPhone, with more columns in
/// phone windows too wide for three-up (the iPhone Duo's inner display). iPad
/// retains the wider Home-like rails that make better use of its additional
/// width.
struct IOSPersonalMediaPosterLayout: View {
    let items: [KyroMediaItem]
    let onUserStateChanged: (KyroMediaItem, MediaItemUserState) -> Void

    @Environment(AppRouter.self) private var router
    @State private var uiCustomization = UICustomizationPreferences.shared
    @State private var gridWidth: CGFloat = 0
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @ViewBuilder
    var body: some View {
        if UIDevice.current.userInterfaceIdiom == .phone {
            phoneGrid
        } else {
            tabletCarouselRows
        }
    }

    private var phoneGrid: some View {
        let coverAspect: MediaCardAspect =
            (!items.isEmpty && items.allSatisfy(\.isAudiobook)) ? .square : .poster
        return LazyVGrid(columns: phoneColumns, spacing: 12) {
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
                    contentId: item.id.rawValue,
                    aspect: coverAspect,
                    cardWidthOverride: phoneCardWidthOverride,
                    onUserStateChanged: { state in
                        onUserStateChanged(item, state)
                    }
                )
                .frame(maxWidth: .infinity)
            }
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            guard abs(width - gridWidth) >= 0.5 else { return }
            gridWidth = width
        }
    }

    private var tabletCarouselRows: some View {
        let coverAspect: MediaCardAspect =
            (!items.isEmpty && items.allSatisfy(\.isAudiobook)) ? .square : .poster
        return LazyVStack(alignment: .leading, spacing: 24) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, rowItems in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: HomeFeedMetrics.cardSpacing) {
                        ForEach(rowItems) { item in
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
                                contentId: item.id.rawValue,
                                aspect: coverAspect,
                                onUserStateChanged: { state in
                                    onUserStateChanged(item, state)
                                }
                            )
                            .id(item.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .mediaRailScrolling()
                .scrollClipDisabled()
            }
        }
    }

    /// Three-up, or more columns once the phone window is too wide for that
    /// (the iPhone Duo's inner display).
    private var phoneColumns: [GridItem] {
        if let fit = widePhonePosterFit {
            return fit.columns
        }
        return Array(
            repeating: GridItem(.flexible(), spacing: 8, alignment: .top),
            count: 3
        )
    }

    private var widePhonePosterFit: AdaptiveColumns.PosterGridFit? {
        AdaptiveColumns.widePhonePosterFit(
            containerWidth: gridWidth,
            posterSize: uiCustomization.cardPresentation.posterSize,
            verticalSizeClass: verticalSizeClass
        )
    }

    /// MediaCard scales overrides by the selected global preference. Cancel
    /// that scale, then cap the standard width to the measured grid cell.
    private var phoneCardWidthOverride: CGFloat {
        if let fit = widePhonePosterFit {
            return fit.cardWidth / uiCustomization.cardPresentation.posterSize.scale
        }
        return AdaptiveColumns.fittedPosterWidth(
            containerWidth: gridWidth,
            columnCount: 3,
            spacing: 8
        ) / uiCustomization.cardPresentation.posterSize.scale
    }

    private var rows: [[KyroMediaItem]] {
        stride(from: 0, to: items.count, by: 6).map { start in
            let end = min(start + 6, items.count)
            return Array(items[start..<end])
        }
    }
}
#endif

/// Grid of the user's favorited items.
struct FavoritesView: View {
    let showsNavigationTitle: Bool
    let usesTVTopMenu: Bool
    var focusRequest: Int
    var isTopMenuFocused: Bool

    @State private var items: [KyroMediaItem] = []
    @State private var isLoading = false
    @State private var error: ErrorState?
    @State private var uiCustomization = UICustomizationPreferences.shared
    #if os(tvOS)
    @State private var selectedSection: PersonalMediaSection = .movies
    @FocusState private var focusedSection: PersonalMediaSection?
    @State private var lastAppliedFocusRequest = 0
    #endif
    @Environment(AppRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var hSize
    #if os(iOS)
    @State private var selectedSection: PersonalMediaSection = .movies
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

    #if os(iOS)
    private var iosGridContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                let visibleItems = filteredIOSItems
                IOSPersonalMediaSectionPicker(selection: $selectedSection)

                if visibleItems.isEmpty {
                    iosSelectedSectionEmptyState
                } else {
                    IOSPersonalMediaPosterLayout(items: visibleItems) { item, state in
                        guard !state.isFavorite else { return }
                        withAnimation {
                            items.removeAll { $0.id == item.id }
                        }
                    }
                }
            }
            .padding(KyroLayout.padding)
        }
        .reportsPageChromeScroll()
    }

    private var filteredIOSItems: [KyroMediaItem] {
        items.filter(selectedSection.includes)
    }

    private var iosSelectedSectionEmptyState: some View {
        ContentUnavailableView(
            "No Favorite \(selectedSection.rawValue)",
            systemImage: selectedSection == .movies ? "film" : "tv",
            description: Text("Add favorites from a detail page and they will appear here.")
        )
        .frame(maxWidth: .infinity, minHeight: 360)
    }
    #endif

    var body: some View {
        Group {
            if !items.isEmpty {
                #if os(iOS)
                iosGridContent
                #else
                gridContent
                #endif
            } else if let error {
                ErrorView(state: error, onRetry: { Task { await loadFavorites() } })
            } else if isLoading {
                Color.clear
                #if os(tvOS)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .tvPageFocusOwner(
                        focusRequest: focusRequest,
                        isTopMenuFocused: isTopMenuFocused,
                        accessibilityLabel: "Loading favorites"
                    )
                #endif
            } else {
                EmptyStateView(
                    icon: "heart",
                    title: "No favorites",
                    subtitle: "Tap the heart icon on any item to add it here"
                )
                #if os(tvOS)
                .tvPageFocusOwner(
                    focusRequest: focusRequest,
                    isTopMenuFocused: isTopMenuFocused,
                    accessibilityLabel: "No favorites"
                )
                #endif
            }
        }
        .kyroPageBackground()
        .modifier(PersonalListNavigationChrome(title: showsNavigationTitle ? "Favorites" : nil))
        .task {
            await loadFavorites()
        }
        .refreshable {
            await loadFavorites()
        }
        #if os(tvOS)
        .onChange(of: items.map(\.id.rawValue)) { _, _ in applyFocusRequest(focusRequest) }
        #endif
    }

    @ViewBuilder
    private var gridContent: some View {
        #if os(tvOS)
        tvGridContent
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
                            guard !state.isFavorite else { return }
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
    private var filteredItems: [KyroMediaItem] {
        items.filter(selectedSection.includes)
    }

    private var tvGridContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 40) {
                let visibleItems = filteredItems
                if usesTVTopMenu {
                    Text("Favorites")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(Color.kyroOnSurface)
                }

                sectionSelector

                if visibleItems.isEmpty {
                    selectedSectionEmptyState
                } else {
                    LazyVGrid(
                        columns: columns,
                        alignment: .leading,
                        spacing: 60
                    ) {
                        ForEach(visibleItems) { item in
                            favoriteCard(for: item)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .focusSection()
                }
            }
            .padding(.horizontal, KyroLayout.safePadding)
            .padding(.top, usesTVTopMenu ? TVTopMenuLayout.contentTopInset : 20)
            .padding(.bottom, KyroLayout.safePadding)
        }
        .modifier(TVMenuEntryScroll(request: focusRequest, isTopMenuFocused: isTopMenuFocused, onReady: applyFocusRequest))
    }

    private var sectionSelector: some View {
        HStack(spacing: 14) {
            ForEach(PersonalMediaSection.allCases) { section in
                Button {
                    withAnimation(.easeInOut(duration: KyroLayout.normalDuration)) {
                        selectedSection = section
                    }
                } label: {
                    Text(section.rawValue)
                        .font(.system(size: 24, weight: .semibold))
                        .lineLimit(1)
                }
                .buttonStyle(FavoriteSectionPillStyle(isSelected: selectedSection == section))
                .accessibilityAddTraits(selectedSection == section ? .isSelected : [])
                .focused($focusedSection, equals: section)
            }

            Spacer(minLength: 0)
        }
        .focusSection()
    }

    private var selectedSectionEmptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: selectedSection == .movies ? "film" : "tv")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(Color.kyroOnSurface.opacity(0.34))

            Text("No favorite \(selectedSection.rawValue.lowercased())")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Color.kyroOnSurface)

            Text("Add favorites from any detail page and they will appear here.")
                .font(.system(size: 22))
                .foregroundStyle(Color.kyroSecondaryText)
        }
        .frame(maxWidth: .infinity, minHeight: 430)
    }

    private func favoriteCard(for item: KyroMediaItem) -> some View {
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
            aspect: item.isAudiobook ? .square : .poster,
            cardWidthOverride: tvCardWidthOverride,
            onUserStateChanged: { state in
                guard !state.isFavorite else { return }
                withAnimation(.easeInOut(duration: KyroLayout.normalDuration)) {
                    items.removeAll { $0.id == item.id }
                }
            }
        )
    }

    /// `MediaCard` applies the global size preference after this override;
    /// divide it out so the final eight-across grid stays at 176 points.
    private var tvCardWidthOverride: CGFloat {
        KyroLayout.Skyline.densePosterCardWidth
            / uiCustomization.cardPresentation.posterSize.scale
    }

    private func applyFocusRequest(_ request: Int) {
        guard usesTVTopMenu,
              request > 0,
              request != lastAppliedFocusRequest,
              !isTopMenuFocused,
              !items.isEmpty else { return }
        lastAppliedFocusRequest = request
        focusedSection = selectedSection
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

    private func loadFavorites() async {
        if items.isEmpty,
           let cached: [KyroMediaItem] = ResponseCache.shared.get(CacheKey.favorites) {
            items = cached
        }
        if items.isEmpty {
            isLoading = true
        }
        error = nil
        do {
            let loaded = try await MediaServerGate.favoriteItems()
            ResponseCache.shared.set(loaded, for: CacheKey.favorites)
            items = loaded
        } catch let err {
            if items.isEmpty {
                self.error = ErrorState(err)
            }
        }
        isLoading = false
    }
}

#if os(tvOS)
private struct FavoriteSectionPillStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        FavoriteSectionPillBody(
            configuration: configuration,
            isSelected: isSelected
        )
    }
}

private struct FavoriteSectionPillBody: View {
    let configuration: ButtonStyleConfiguration
    let isSelected: Bool
    @Environment(\.isFocused) private var isFocused

    var body: some View {
        configuration.label
            .padding(.horizontal, 28)
            .padding(.vertical, 12)
            .foregroundStyle(isFocused ? Color.kyroBackground : Color.kyroOnSurface)
            .background(
                Capsule().fill(
                    isFocused
                        ? Color.kyroOnSurface
                        : (isSelected
                            ? Color.kyroChromeSelectedFill
                            : Color.kyroChromeRestingFill)
                )
            )
            .overlay(
                Capsule().strokeBorder(
                    isFocused
                        ? Color.clear
                        : (isSelected
                            ? Color.kyroChromeSelectedBorder
                            : Color.kyroChromeRestingBorder),
                    lineWidth: 1
                )
            )
            .scaleEffect(isFocused ? 1.04 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .focusEffectDisabled()
            .animation(.easeOut(duration: KyroLayout.fastDuration), value: isFocused)
    }
}
#endif
