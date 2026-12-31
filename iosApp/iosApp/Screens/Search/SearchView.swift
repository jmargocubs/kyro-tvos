import SwiftUI

/// Full-screen unified search. One query fans out into independent Silo and Live TV sections.
struct SearchView: View {
    @State private var coordinator: UnifiedSearchCoordinator
    @State private var selectedFilter: UnifiedSearchFilter = .all
    @State private var liveTVVisibleLimit = UnifiedSearchResultsSection.combinedPreviewLimit
    @State private var programVisibleLimit = UnifiedSearchResultsSection.combinedPreviewLimit
    #if os(iOS)
    /// The program whose Guide detail sheet is up, resolved at tap time.
    @State private var programDetail: SearchProgramDetail?
    /// Set by the sheet's Watch button; played only after the sheet has gone and the program is
    /// resolved again, so a guide change while the sheet was up can never start a stale channel.
    @State private var pendingProgramWatch: UnifiedProgramSearchResult?
    @State private var programDetailInvalidated = false
    @State private var isProgramUnavailable = false
    #endif
    @State private var liveTVService: LiveTVService
    @State private var serverRegistry = ServerRegistry.shared
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(iOS)
    @FocusState private var isSearchFieldFocused: Bool
    #endif
    private let usesTVTopMenuInset: Bool
    /// Whether this screen lists TV programs: iPhone and iPad only, and off for a "before" capture.
    private let showsPrograms: Bool
    /// A query handed over by Siri. Search replaces whatever the field held
    /// with it, then clears it so no later Search picks it up again.
    @Binding private var seededQuery: AppRouter.SearchRequest?

    private var siloAdapter: UnifiedSearchSiloAdapter {
        coordinator.silo as! UnifiedSearchSiloAdapter
    }
    private var viewModel: SearchViewModel { siloAdapter.searchModel }
    private var requestsViewModel: RequestSearchSectionViewModel { siloAdapter.requestSearchModel }

    @MainActor
    init(
        usesTVTopMenuInset: Bool = true,
        seededQuery: Binding<AppRouter.SearchRequest?> = .constant(nil),
        liveTVService: LiveTVService? = nil,
        programSearchEnabled: Bool = true
    ) {
        let liveTVService = liveTVService ?? LiveTVService.shared
        let searchModel = SearchViewModel(includesPeople: true, includesEpisodes: true)
        // The unified search has only All / Movies & TV / Live TV filters. Its Silo scope is video
        // with episodes, not audiobooks, regardless of the device's optional audiobook tab.
        searchModel.audiobooksEnabled = false
        let requestModel = RequestSearchSectionViewModel()
        // TV program search is shown on iPhone and iPad only; elsewhere it never runs.
        #if os(iOS)
        let programs: UnifiedSearchProgramSource? = programSearchEnabled ? .live(service: liveTVService) : nil
        #else
        let programs: UnifiedSearchProgramSource? = nil
        #endif
        _coordinator = State(initialValue: UnifiedSearchCoordinator(
            silo: UnifiedSearchSiloAdapter(searchModel: searchModel,
                                           requestSearchModel: requestModel),
            catalogSnapshot: { liveTVService.unifiedSearchCatalogSnapshot() },
            programs: programs
        ))
        self.usesTVTopMenuInset = usesTVTopMenuInset
        #if os(iOS)
        self.showsPrograms = programSearchEnabled
        #else
        self.showsPrograms = false
        #endif
        self._seededQuery = seededQuery
        self._liveTVService = State(initialValue: liveTVService)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: KyroLayout.padding) {
                if shouldShowFilters {
                    filterControl
                    #if os(tvOS)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .focusSection()
                    #elseif os(macOS)
                        .padding(.horizontal, KyroLayout.padding)
                    #endif
                }
                content
            }
            #if !os(tvOS)
            .padding(.horizontal, KyroLayout.padding)
            #endif
            #if os(tvOS)
            .padding(.top, usesTVTopMenuInset ? TVTopMenuLayout.contentTopInset : KyroLayout.padding)
            #else
            .padding(.top, KyroLayout.smallPadding)
            #endif
#if os(tvOS)
            .kyroFormWidth(tvSearchContentWidth)
#endif
        }
        .kyroPageBackground()
        #if os(tvOS)
        .safeAreaPadding(.horizontal, tvSearchSafeHorizontalPadding)
        #endif
        .navigationTitle("Search")
        .kyroNavigationTitleDisplayMode(.inline)
        .kyroToolbarColorSchemeDark()
        .kyroNavigationBarSurfaceBackground()
        .kyroSearchable(text: searchText, prompt: "Search movies, series, and live TV...")
        #if os(iOS)
        .searchFocused($isSearchFieldFocused)
        .task {
            // A Siri search shows its results; the keyboard would cover them.
            guard seededQuery == nil else { return }
            await focusSearchField()
        }
        .onChange(of: router.presentedItemDetail != nil) { _, isPresented in
            // On iPad the detail sheet leaves Search on screen, so the field
            // stays first responder under it and its keyboard returns over the sheet.
            if isPresented { isSearchFieldFocused = false }
        }
        #endif
        .task(id: seededQuery?.id) {
            guard let seed = seededQuery else { return }
            selectedFilter = .all
            searchText.wrappedValue = seed.query
            seededQuery = nil
        }
        .onAppear {
            coordinator.synchronizeSiloIdentity(restartSearch: false)
            coordinator.resumeAfterDismissalIfNeeded()
            Task { await coordinator.catalogDidChange() }
        }
        .onDisappear {
            coordinator.cancelForDismissal()
        }
        .onChange(of: router.authState) { _, _ in
            coordinator.synchronizeSiloIdentity()
        }
        .onChange(of: serverRegistry.activeServerId) { _, _ in
            coordinator.synchronizeSiloIdentity()
        }
        .onChange(of: liveTVService.selectedProviderID) { _, _ in
            Task { await coordinator.catalogDidChange() }
        }
        .onChange(of: liveTVService.channelCatalogRevision) { _, _ in
            Task { await coordinator.catalogDidChange() }
        }
        // A new, removed or refreshed guide, or a change in its freshness or loading, drops finished
        // program results at once and searches again; an unchanged guide reuses its index.
        .onChange(of: liveTVService.guideGenerations) { _, _ in
            Task { await coordinator.catalogDidChange() }
        }
        .onChange(of: liveTVService.isGuideStale) { _, _ in
            Task { await coordinator.catalogDidChange() }
        }
        .onChange(of: liveTVService.isGuideLoading) { _, _ in
            Task { await coordinator.catalogDidChange() }
        }
        #if os(iOS)
        .sheet(item: $programDetail, onDismiss: programDetailDismissed) { item in
            LiveTVProgramDetailView(detail: item.detail) {
                pendingProgramWatch = item.result
                programDetail = nil
            }
        }
        .onChange(of: coordinator.programResults) { _, results in
            // The guide or catalog changed under an open detail sheet: close it, then explain.
            guard let item = programDetail, !results.contains(where: { $0.id == item.result.id }) else { return }
            pendingProgramWatch = nil
            programDetailInvalidated = true
            programDetail = nil
        }
        .alert("Program Unavailable", isPresented: $isProgramUnavailable) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The TV guide changed, so this listing is no longer current. Check the updated results.")
        }
        #endif
    }

    private var searchText: Binding<String> {
        Binding(
            get: { viewModel.query },
            set: { value in
                viewModel.query = value
                liveTVVisibleLimit = UnifiedSearchResultsSection.combinedPreviewLimit
                programVisibleLimit = UnifiedSearchResultsSection.combinedPreviewLimit
                coordinator.onQueryChanged(value)
            }
        )
    }

    private var shouldShowFilters: Bool {
        !viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @ViewBuilder
    private var filterControl: some View {
        #if os(iOS)
        Menu {
            ForEach(UnifiedSearchFilter.allCases) { filter in
                Button {
                    selectedFilter = filter
                } label: {
                    if selectedFilter == filter {
                        Label(filter.title, systemImage: "checkmark")
                    } else {
                        Text(filter.title)
                    }
                }
                .accessibilityAddTraits(selectedFilter == filter ? .isSelected : [])
            }
        } label: {
            HStack(spacing: 6) {
                Text(selectedFilter.title)
                    .font(.kyroBody)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption)
                    .bold()
                    .imageScale(.small)
            }
            .foregroundStyle(Color.kyroOnSurface)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(Capsule().fill(Color.kyroChromeRestingFill))
            .overlay(Capsule().strokeBorder(Color.kyroChromeRestingBorder, lineWidth: 1))
            .contentShape(Capsule())
        }
        .menuOrder(.fixed)
        .accessibilityLabel("Search filter")
        .accessibilityValue(selectedFilter.title)
        .frame(maxWidth: .infinity, alignment: .leading)
        #elseif os(tvOS)
        HStack(spacing: 16) {
            ForEach(UnifiedSearchFilter.allCases) { filter in
                Button(filter.title) { selectedFilter = filter }
                    .buttonStyle(TVKyroChipStyle(isSelected: selectedFilter == filter))
                    .accessibilityAddTraits(selectedFilter == filter ? .isSelected : [])
            }
        }
        #else
        Picker("Search filter", selection: $selectedFilter) {
            ForEach(UnifiedSearchFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        #endif
    }

    @ViewBuilder
    private var content: some View {
        if !shouldShowFilters {
            VStack {
                Spacer(minLength: 80)
                EmptyStateView(
                    icon: "magnifyingglass",
                    title: "Search \(AppBrand.name)",
                    subtitle: "Find movies, series, people, and live TV"
                )
            }
        } else {
            VStack(alignment: .leading, spacing: KyroLayout.padding) {
                if selectedFilter.showsMoviesAndTV { moviesAndTVSection }
                if selectedFilter.showsLiveTV { liveTVSection }
                #if os(iOS)
                // Without a provider the channel section already says so; programs stay out of the way.
                if showsPrograms, selectedFilter.showsLiveTV, !liveTVService.providers.isEmpty { programSection }
                #endif
            }
        }
    }

    private var moviesAndTVSection: some View {
        let isCombined = selectedFilter == .all
        let visibleItems = isCombined ? Array(viewModel.results.prefix(6)) : viewModel.results
        let hasMoreTitles = viewModel.hasMore || viewModel.total > visibleItems.count
        let contentCount = viewModel.results.count + viewModel.people.count + requestsViewModel.results.count

        return VStack(alignment: .leading, spacing: KyroLayout.padding) {
            sectionHeader(
                title: "Movies & TV",
                count: coordinator.isSiloIdentityCurrent ? coordinator.siloState.resultCount : 0,
                showsSeeAll: isCombined && hasMoreTitles,
                seeAll: { selectedFilter = UnifiedSearchFilter.all.seeAllFilter(for: .moviesAndTV) }
            )

            if !coordinator.isSiloIdentityCurrent {
                sourceMessage("Updating Silo results for this profile…", symbol: "arrow.clockwise")
            } else {
                if !viewModel.people.isEmpty { peopleSection }
                if !visibleItems.isEmpty {
                    titleResults(items: visibleItems, showsPagination: !isCombined)
                }
                if !requestsViewModel.results.isEmpty {
                    RequestSearchSectionView(viewModel: requestsViewModel)
                }
                if contentCount == 0 {
                    siloEmptyOrStatus
                } else if coordinator.siloState.phase == .partialFailure,
                          let message = coordinator.siloState.message {
                    sourceMessage(message, symbol: "exclamationmark.triangle")
                }
            }
        }
    }

    @ViewBuilder
    private var siloEmptyOrStatus: some View {
        switch coordinator.siloState.phase {
        case .debouncing, .loading:
            searchLoading
        case .failed, .partialFailure:
            if let error = viewModel.error {
                ErrorView(state: error, onRetry: { coordinator.retrySilo() })
            } else {
                sourceMessage(coordinator.siloState.message ?? "Silo search failed.",
                             symbol: "exclamationmark.triangle", retry: coordinator.retrySilo)
            }
        case .unavailable:
            sourceMessage(coordinator.siloState.message ?? "Silo search is unavailable.",
                         symbol: "person.crop.circle")
        case .loaded:
            EmptyStateView(icon: "magnifyingglass", title: "No Movies & TV results",
                           subtitle: "Try a different search term")
        case .idle:
            EmptyView()
        }
    }

    private var liveTVSection: some View {
        let isCombined = selectedFilter == .all
        let count = coordinator.liveTVResults.count
        let visibleLimit = isCombined ? UnifiedSearchResultsSection.combinedPreviewLimit : liveTVVisibleLimit
        let visibleResults = Array(coordinator.liveTVResults.prefix(visibleLimit))
        let hasMore = UnifiedSearchResultsSection.hasAdditionalResults(total: count, visible: visibleResults.count)
        let catalogIsCurrent = coordinator.isLiveTVCatalogCurrent(
            providerID: liveTVService.selectedProviderID,
            revision: liveTVService.channelCatalogRevision
        )

        return VStack(alignment: .leading, spacing: KyroLayout.smallPadding) {
            sectionHeader(
                title: UnifiedProgramSearchPresentation.sectionTitle(.liveTV, filter: selectedFilter),
                count: catalogIsCurrent ? coordinator.liveTVState.resultCount : 0,
                showsSeeAll: isCombined && hasMore,
                seeAll: {
                    selectedFilter = UnifiedSearchFilter.all.seeAllFilter(for: .liveTV)
                    liveTVVisibleLimit = min(UnifiedSearchResultsSection.liveTVPageSize, count)
                }
            )

            if !catalogIsCurrent {
                sourceMessage("Updating channels…", symbol: "arrow.clockwise")
            } else if !visibleResults.isEmpty {
                #if os(tvOS)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 30), count: 3), spacing: 30) {
                    ForEach(visibleResults) { result in
                        tvChannelCard(result)
                    }
                }
                .focusSection()
                #else
                LazyVStack(spacing: KyroLayout.smallPadding) {
                    ForEach(visibleResults) { result in
                        liveTVResultRow(result)
                    }
                }
                #endif
                if !isCombined && hasMore {
                    Button("Load More Channels") {
                        liveTVVisibleLimit = UnifiedSearchResultsSection.nextVisibleLimit(
                            current: liveTVVisibleLimit,
                            total: count
                        )
                    }
                    .searchActionStyle()
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
            } else {
                liveTVEmptyOrStatus
            }
        }
    }

    @ViewBuilder
    private var liveTVEmptyOrStatus: some View {
        switch coordinator.liveTVState.phase {
        case .debouncing, .loading:
            HStack(spacing: 10) {
                ProgressView().tint(KyroTheme.accentInk)
                Text("Searching Live TV…").font(.kyroBody).foregroundStyle(Color.kyroSecondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, KyroLayout.smallPadding)
        case .failed, .partialFailure:
            sourceMessage(coordinator.liveTVState.message ?? "Live TV search failed.",
                          symbol: "exclamationmark.triangle", retry: coordinator.retryLiveTV)
        case .unavailable:
            sourceMessage(coordinator.liveTVState.message ?? "Live TV is unavailable.",
                          symbol: "dot.radiowaves.left.and.right")
        case .loaded:
            Text("No Live TV results")
                .font(.kyroBody)
                .foregroundStyle(Color.kyroSecondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, KyroLayout.smallPadding)
        case .idle:
            EmptyView()
        }
    }

    private func sectionHeader(title: String, count: Int, showsSeeAll: Bool,
                               seeAll: @escaping () -> Void) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.kyroHeadline)
                .foregroundStyle(Color.kyroOnSurface)
            if count > 0 {
                Text("\(count)")
                    .font(.kyroCaption)
                    .foregroundStyle(Color.kyroSecondaryText)
            }
            Spacer(minLength: 8)
            if showsSeeAll {
                Button("See All", action: seeAll)
                    .searchActionStyle()
                    .accessibilityHint("Show all \(title) search results")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sourceMessage(_ message: String, symbol: String,
                               retry: (() -> Void)? = nil) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(Color.kyroSecondaryText)
            Text(message)
                .font(.kyroBody)
                .foregroundStyle(Color.kyroSecondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let retry {
                Button("Retry", action: retry)
                    .searchActionStyle()
            }
        }
        .padding(.vertical, KyroLayout.smallPadding)
    }

    #if os(tvOS)
    private func tvChannelCard(_ result: UnifiedLiveTVSearchResult) -> some View {
        Button {
            openLiveTVResult(result)
        } label: {
            HStack(spacing: 24) {
                Group {
                    if let logoURL = result.logoURL {
                        AsyncImageView(url: logoURL.absoluteString, targetSize: CGSize(width: 130, height: 84),
                                       contentMode: .fit, placeholderStyle: .surface, placeholderSymbol: "tv")
                    } else {
                        Image(systemName: "tv").font(.system(size: 44)).foregroundStyle(KyroTheme.textSecondary)
                    }
                }
                .frame(width: 130, height: 84)
                VStack(alignment: .leading, spacing: 6) {
                    Text(result.name).font(.system(size: 27, weight: .semibold)).lineLimit(2)
                    if !result.category.isEmpty {
                        Text(result.category).font(.system(size: 23)).foregroundStyle(KyroTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: 140)
            .background(Color.kyroSurface, in: RoundedRectangle(cornerRadius: KyroLayout.cornerRadius))
        }
        .buttonStyle(TVKyroCardFocusStyle(cornerRadius: KyroLayout.cornerRadius))
        .accessibilityLabel("Play Live TV channel \(result.name), \(result.category)")
    }
    #endif

    private func liveTVResultRow(_ result: UnifiedLiveTVSearchResult) -> some View {
        Button {
            openLiveTVResult(result)
        } label: {
            HStack(spacing: 12) {
                liveTVLogo(result.logoURL)
                VStack(alignment: .leading, spacing: 4) {
                    Text(result.name)
                        .font(.kyroBody.weight(.semibold))
                        .foregroundStyle(Color.kyroOnSurface)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text(result.category.isEmpty ? "Uncategorized" : result.category)
                            .font(.kyroCaption)
                            .foregroundStyle(Color.kyroSecondaryText)
                            .lineLimit(1)
                        Text("LIVE TV")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(KyroTheme.accentInk)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(KyroTheme.accentInk.opacity(0.12), in: Capsule())
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(KyroTheme.accentInk)
            }
            .padding(.horizontal, KyroLayout.smallPadding)
            .padding(.vertical, 8)
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .background(Color.kyroSurfaceElevated.opacity(0.45),
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play Live TV channel \(result.name), \(result.category)")
    }

    /// A channel's logo (credential-free URL) or the Live TV placeholder; shared by channel and program rows.
    @ViewBuilder
    private func liveTVLogo(_ logoURL: URL?) -> some View {
        if let logoURL {
            AsyncImageView(url: logoURL.absoluteString,
                           targetSize: CGSize(width: 56, height: 42),
                           contentMode: .fit, placeholderStyle: .surface,
                           placeholderSymbol: "tv")
                .frame(width: 56, height: 42)
        } else {
            Image(systemName: "tv")
                .font(.title3)
                .foregroundStyle(KyroTheme.accentInk)
                .frame(width: 56, height: 42)
                .background(Color.kyroSurfaceElevated, in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private func openLiveTVResult(_ result: UnifiedLiveTVSearchResult) {
        Task { @MainActor in
            guard let channel = await coordinator.resolveChannel(for: result),
                  liveTVService.canPlay(channel) else {
                await coordinator.catalogDidChange()
                return
            }
            playLiveTVChannel(channel)
        }
    }

    /// The one playback entry from Search, for channel results and a program's Watch action.
    private func playLiveTVChannel(_ channel: LiveTVChannel) {
        #if os(iOS)
        if KyroUnifiedNavigation.isActive {
            liveTVService.choose(channel, from: .shell)
        } else {
            // Classic navigation owns its Live TV player cover on the list presenter.
            // Selecting first is safe: the pushed Live TV surface observes the shared presentation.
            liveTVService.choose(channel, from: .list)
            KyroLiveTVEntry.open(router: router)
        }
        #else
        liveTVService.choose(channel, from: .list)
        KyroLiveTVEntry.open(router: router)
        #endif
    }

    #if os(iOS)
    // MARK: - TV programs

    /// Programs after channels, never mixed in. Status, the ended-program cut-off and the header
    /// count follow the clock each minute; the coordinator and index are not touched by the tick.
    private var programSection: some View {
        TimelineView(.everyMinute) { context in
            programSectionContent(now: context.date)
        }
    }

    private func programSectionContent(now: Date) -> some View {
        let isCombined = selectedFilter == .all
        let available = UnifiedProgramSearchPresentation.visible(coordinator.programResults, at: now)
        let limit = isCombined ? UnifiedSearchResultsSection.combinedPreviewLimit : programVisibleLimit
        let shown = Array(available.prefix(limit))
        let hasMore = UnifiedSearchResultsSection.hasAdditionalResults(total: available.count, visible: shown.count)
        let title = UnifiedProgramSearchPresentation.sectionTitle(.programs, filter: selectedFilter)

        return VStack(alignment: .leading, spacing: KyroLayout.smallPadding) {
            sectionHeader(
                title: title,
                count: available.count,
                showsSeeAll: isCombined && hasMore,
                seeAll: {
                    selectedFilter = UnifiedSearchFilter.all.seeAllFilter(for: .programs)
                    programVisibleLimit = min(UnifiedSearchResultsSection.liveTVPageSize, available.count)
                }
            )

            if !shown.isEmpty {
                LazyVStack(spacing: KyroLayout.smallPadding) {
                    ForEach(shown) { result in
                        programResultRow(result, now: now)
                    }
                }
                if !isCombined && hasMore {
                    Button("Load More Programs") {
                        programVisibleLimit = UnifiedSearchResultsSection.nextVisibleLimit(
                            current: programVisibleLimit,
                            total: available.count
                        )
                    }
                    .font(.kyroBody.weight(.semibold))
                    .foregroundStyle(KyroTheme.accentInk)
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
            } else {
                programEmptyOrStatus
            }
        }
    }

    @ViewBuilder
    private var programEmptyOrStatus: some View {
        let status = coordinator.programState
        if let message = UnifiedProgramSearchPresentation.emptyMessage(for: status) {
            switch status.phase {
            case .debouncing, .loading:
                HStack(spacing: 10) {
                    ProgressView().tint(KyroTheme.accentInk)
                    Text(message.text).font(.kyroBody).foregroundStyle(Color.kyroSecondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, KyroLayout.smallPadding)
            case .failed, .partialFailure:
                sourceMessage(message.text, symbol: message.symbol, retry: coordinator.retryPrograms)
            default:
                sourceMessage(message.text, symbol: message.symbol)
            }
        }
    }

    private func programResultRow(_ result: UnifiedProgramSearchResult, now: Date) -> some View {
        let state = UnifiedProgramSearchPresentation.state(of: result, at: now)
        let statusTint = state == .live ? KyroTheme.accentInk : Color.kyroSecondaryText
        return Button {
            openProgramResult(result)
        } label: {
            HStack(spacing: 12) {
                liveTVLogo(result.logoURL)
                VStack(alignment: .leading, spacing: 3) {
                    Text(result.title)
                        .font(.kyroBody.weight(.semibold))
                        .foregroundStyle(Color.kyroOnSurface)
                        .lineLimit(1)
                    if let subtitle = result.subtitle {
                        Text(subtitle)
                            .font(.kyroCaption)
                            .foregroundStyle(Color.kyroSecondaryText)
                            .lineLimit(1)
                    }
                    Text(result.channelName)
                        .font(.kyroCaption)
                        .foregroundStyle(Color.kyroSecondaryText)
                        .lineLimit(1)
                    // Badge and time share a line when both fit on it; otherwise the badge sits above
                    // the time, so the time is never cut off and wraps only as a last resort.
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 3) {
                            programStatusBadge(state: state, tint: statusTint)
                            programTimeRange(result, now: now, allowsWrap: true)
                        }
                    } else {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 6) {
                                programStatusBadge(state: state, tint: statusTint)
                                programTimeRange(result, now: now, allowsWrap: false)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                programStatusBadge(state: state, tint: statusTint)
                                programTimeRange(result, now: now, allowsWrap: true)
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: state == .live ? "play.circle" : "info.circle")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(KyroTheme.accentInk)
            }
            .padding(.horizontal, KyroLayout.smallPadding)
            .padding(.vertical, 8)
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .background(Color.kyroSurfaceElevated.opacity(0.45),
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(UnifiedProgramSearchPresentation.accessibilityLabel(result, now: now))
        .accessibilityHint("Shows program details")
    }

    private func programStatusBadge(state: UnifiedProgramSearchPresentation.AiringState, tint: Color) -> some View {
        Text(UnifiedProgramSearchPresentation.badge(for: state))
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .foregroundStyle(tint)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(tint.opacity(0.12), in: Capsule())
    }

    private func programTimeRange(_ result: UnifiedProgramSearchResult, now: Date, allowsWrap: Bool) -> some View {
        Text(UnifiedProgramSearchPresentation.timeRange(result, now: now))
            .font(.kyroCaption)
            .foregroundStyle(Color.kyroSecondaryText)
            .lineLimit(allowsWrap ? 2 : 1)
            .minimumScaleFactor(allowsWrap ? 0.8 : 1)
    }

    /// Resolves against the current provider, catalog and guide, then shows the Guide's sheet.
    private func openProgramResult(_ result: UnifiedProgramSearchResult) {
        Task { @MainActor in
            guard let resolved = await coordinator.resolveProgram(for: result) else {
                isProgramUnavailable = true
                await coordinator.catalogDidChange()
                return
            }
            isSearchFieldFocused = false
            programDetail = SearchProgramDetail(result: result,
                                                detail: LiveTVGuideDetail(channel: resolved.channel,
                                                                          program: resolved.program))
        }
    }

    /// Runs once the sheet is gone. Watch plays only a program that still resolves and a channel
    /// that playback accepts; anything else explains itself instead of starting a stale stream.
    private func programDetailDismissed() {
        if programDetailInvalidated {
            programDetailInvalidated = false
            isProgramUnavailable = true
            return
        }
        guard let result = pendingProgramWatch else { return }
        pendingProgramWatch = nil
        Task { @MainActor in
            guard let resolved = await coordinator.resolveProgram(for: result),
                  liveTVService.canPlay(resolved.channel) else {
                isProgramUnavailable = true
                await coordinator.catalogDidChange()
                return
            }
            playLiveTVChannel(resolved.channel)
        }
    }
    #endif

    /// A new search with nothing to show yet: reuse the existing catalog grid's loading skeleton.
    @ViewBuilder
    private var searchLoading: some View {
        #if os(tvOS)
        HStack {
            Spacer()
            ProgressView().tint(.kyroOnSurface).padding()
            Spacer()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Searching")
        #else
        CatalogGrid(items: [], isLoading: true, hasMore: false, onItemTap: { _ in }, onLoadMore: {})
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Searching")
        #endif
    }

    /// Matching actors, directors, and other credited people. Each opens the person's page.
    private var peopleSection: some View {
        let people = viewModel.people.map(KyroCastMember.init(searchResult:))
        let openPerson: (String) -> Void = { router.navigate(to: .personDetail(personId: $0)) }
        #if os(tvOS)
        return VStack(alignment: .leading, spacing: TVDetailLayout.sectionHeaderSpacing) {
            TVSectionHeader(title: "People")
            TVDetailCastRail(cast: people, onTap: openPerson)
        }
        #else
        return VStack(alignment: .leading, spacing: 14) {
            PhoneSectionHeader(title: "People")
            PhoneCastRail(cast: people, onTap: openPerson)
                .padding(.horizontal, -KyroLayout.padding)
        }
        #endif
    }

    private func titleResults(items: [KyroMediaItem], showsPagination: Bool) -> some View {
        VStack(alignment: .leading, spacing: KyroLayout.padding) {
            Text("\(viewModel.total) result\(viewModel.total == 1 ? "" : "s")")
                .font(.kyroCaption)
                .foregroundColor(.kyroSecondaryText)
            SearchTitleResultsGrid(
                items: items,
                isLoading: showsPagination && viewModel.isSearching,
                hasMore: showsPagination && viewModel.hasMore,
                onLoadMore: {
                    guard showsPagination else { return }
                    Task { await coordinator.loadMoreSilo() }
                }
            )
        }
    }

#if os(tvOS)
    private var tvSearchSafeHorizontalPadding: CGFloat { TVScreenLayout.pageHorizontalInset }
    private var tvSearchContentWidth: CGFloat { 1760 }
#endif

    #if os(iOS)
    @MainActor
    private func focusSearchField() async {
        await Task.yield()
        isSearchFieldFocused = true
    }
    #endif
}

#if os(iOS)
/// A Guide detail opened from Search, with the result it came from. Like the Guide's own detail
/// it holds the resolved channel only while the sheet is up.
private struct SearchProgramDetail: Identifiable {
    let result: UnifiedProgramSearchResult
    let detail: LiveTVGuideDetail
    var id: String { result.id }
}
#endif

private extension View {
    /// Text buttons beside results: a chip with the white focus fill on Apple TV, red text elsewhere.
    @ViewBuilder
    func searchActionStyle() -> some View {
        #if os(tvOS)
        buttonStyle(TVKyroChipStyle())
        #else
        font(.kyroBody.weight(.semibold)).foregroundStyle(KyroTheme.accentInk)
        #endif
    }
}

/// Title search grid over clean-room `KyroMediaItem` cards (Favorites/Watchlist pattern).
private struct SearchTitleResultsGrid: View {
    let items: [KyroMediaItem]
    let isLoading: Bool
    let hasMore: Bool
    let onLoadMore: () -> Void

    @Environment(AppRouter.self) private var router
    @State private var uiCustomization = UICustomizationPreferences.shared
    @State private var gridWidth: CGFloat = 0
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #endif

    private static let loadMoreLead = 6
    private static let gridSpacing: CGFloat = 8
    #if os(tvOS)
    private static let tvColumnCount = 6
    private static let tvCardWidth: CGFloat = 220
    private static let tvColumnSpacing: CGFloat = 40
    private static let tvRowSpacing: CGFloat = 60
    #endif

    var body: some View {
        let coverAspect: MediaCardAspect =
            (!items.isEmpty && items.allSatisfy(\.isAudiobook)) ? .square : .poster
        VStack(alignment: .leading, spacing: KyroLayout.padding) {
            LazyVGrid(columns: columns, spacing: rowSpacing) {
                if items.isEmpty && isLoading {
                    ForEach(0..<(columns.count * 4), id: \.self) { _ in
                        PosterSkeletonCard()
                    }
                }
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    searchCard(for: item, aspect: coverAspect)
                        .frame(maxWidth: .infinity)
                        .onAppear {
                            guard hasMore,
                                  index >= max(0, items.count - Self.loadMoreLead) else { return }
                            onLoadMore()
                        }
                }
            }
            #if !os(tvOS)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                guard abs(width - gridWidth) >= 0.5 else { return }
                gridWidth = width
            }
            #endif

            if isLoading && !items.isEmpty {
                HStack {
                    Spacer()
                    ProgressView()
                        .tint(.kyroOnSurface)
                        .padding()
                    Spacer()
                }
            }
        }
    }

    private func searchCard(for item: KyroMediaItem, aspect: MediaCardAspect) -> some View {
        MediaCard(
            title: item.title,
            posterUrl: item.posterURLString,
            thumbhash: item.posterThumbhash,
            mediaType: item.mediaTypeKey,
            year: item.year,
            subtitle: item.kind == .episode ? item.subtitle : nil,
            userState: item.userState,
            overlayData: item.cardOverlayData,
            action: {
                router.navigate(to: .itemDetail(contentId: item.id.rawValue))
            },
            playAction: playAction(for: item),
            contentId: item.id.rawValue,
            aspect: aspect,
            cardWidthOverride: cardWidthOverride
        )
    }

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

    #if os(tvOS)
    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Self.tvColumnSpacing, alignment: .top),
            count: AdaptiveColumns.tvPosterCount(
                standardCount: Self.tvColumnCount,
                posterSize: uiCustomization.cardPresentation.posterSize
            )
        )
    }

    private var rowSpacing: CGFloat { Self.tvRowSpacing }

    private var cardWidthOverride: CGFloat? {
        Self.tvCardWidth / uiCustomization.cardPresentation.posterSize.scale
    }
    #else
    private var columns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return Array(
                repeating: GridItem(.flexible(), spacing: Self.gridSpacing, alignment: .top),
                count: horizontalSizeClass == .regular ? 3 : 2
            )
        }
        if let fit = widePhonePosterFit {
            return fit.columns
        }
        return AdaptiveColumns.posters(
            for: horizontalSizeClass,
            posterSize: uiCustomization.cardPresentation.posterSize,
            spacing: Self.gridSpacing
        )
    }

    private var rowSpacing: CGFloat { 12 }

    private var widePhonePosterFit: AdaptiveColumns.PosterGridFit? {
        #if os(iOS)
        AdaptiveColumns.widePhonePosterFit(
            containerWidth: gridWidth,
            posterSize: uiCustomization.cardPresentation.posterSize,
            verticalSizeClass: verticalSizeClass
        )
        #else
        nil
        #endif
    }

    private var cardWidthOverride: CGFloat? {
        #if os(iOS)
        if dynamicTypeSize.isAccessibilitySize { return nil }
        if let fit = widePhonePosterFit {
            return fit.cardWidth / uiCustomization.cardPresentation.posterSize.scale
        }
        guard gridWidth > 0 else { return nil }
        return AdaptiveColumns.fittedPosterWidth(
            containerWidth: gridWidth,
            columnCount: columns.count,
            spacing: Self.gridSpacing,
            maximumWidth: .greatestFiniteMagnitude
        ) / uiCustomization.cardPresentation.posterSize.scale
        #else
        nil
        #endif
    }
    #endif
}

private extension KyroCastMember {
    /// A people search result shown on a cast rail: no role, just the person.
    init(searchResult person: KyroPerson) {
        self.init(
            name: person.name,
            character: nil,
            order: nil,
            personId: person.id,
            tmdbId: person.tmdbId,
            tvdbId: person.tvdbId,
            imdbId: person.imdbId,
            photoUrl: person.photoUrl,
            photoThumbhash: person.photoThumbhash
        )
    }
}
