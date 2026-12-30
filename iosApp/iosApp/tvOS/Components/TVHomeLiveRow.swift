#if os(tvOS)
import SwiftUI

/// Home's row of the viewer's own channels: watched recently, then favorites. It reads the bounded
/// lists the Live TV service already keeps, never the whole catalog, and tunes only on Select.
struct TVHomeLiveRow: View {
    static let rowID = "kyro.home.live"
    static let limit = 14

    let onFocus: (LiveTVChannel, LiveTVProgramPair) -> Void

    @State private var service = LiveTVService.shared
    @State private var programArt = TVProgramArtworkService.shared
    @State private var visibility = TVLiveTVVisibilityStore.shared
    @FocusState private var focused: String?

    static func channels(recents: [LiveTVChannel], favorites: [LiveTVChannel],
                         hidden: TVLiveTVVisibilitySnapshot) -> [LiveTVChannel] {
        var seen = Set<String>()
        return Array((recents + favorites).filter { channel in
            hidden.channels[channel.id] == nil && !hidden.categories.contains(channel.category)
                && seen.insert(channel.id).inserted
        }.prefix(limit))
    }

    private var channels: [LiveTVChannel] {
        let scope = service.selectedProviderID.map {
            TVLiveTVVisibilityScope(profileID: AuthService.shared.profileId ?? "local", providerID: $0)
        }
        return Self.channels(recents: service.recentlyWatchedChannels, favorites: service.favoriteChannels,
                             hidden: visibility.snapshot(for: scope))
    }

    /// Local matching only: games the Sports hub already holds in memory (Home never loads it, so
    /// no provider request) against the cached channel index. Bounded, cancellable, one at a time.
    private func primeMatchupArtwork() async {
        let games = TVSportsStores.hub.liveGames
            .filter { KyroSportsPlaybackEligibility.isInProgress($0) }.prefix(6)
        for game in games {
            guard !Task.isCancelled else { return }
            _ = await service.liveNowMatches(for: game, now: .now)
        }
    }

    private struct FocusSelection: Equatable {
        let channel: LiveTVChannel
        let program: LiveTVProgramPair
    }

    private func focusedSelection(in channels: [LiveTVChannel]) -> FocusSelection? {
        guard let id = focused, let channel = channels.first(where: { $0.id == id }) else { return nil }
        return FocusSelection(channel: channel, program: service.programPair(for: channel))
    }

    var body: some View {
        let channels = channels
        let selection = focusedSelection(in: channels)
        if !channels.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Live Now")
                    .font(.kyroHeadline)
                    .foregroundStyle(Color.kyroOnSurface)
                    .padding(.horizontal, TVScreenLayout.pageHorizontalInset)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 40) {
                        ForEach(channels) { channel in card(channel) }
                    }
                    .padding(.vertical, KyroLayout.Skyline.rowBandCardVerticalPadding)
                }
                .contentMargins(.horizontal, TVScreenLayout.pageHorizontalInset, for: .scrollContent)
                .scrollClipDisabled()
            }
            .focusSection()
            .task(id: service.channelCatalogRevision) { await primeMatchupArtwork() }
            .onChange(of: selection) { _, selection in
                guard let selection else { programArt.cancelPending(except: nil); return }
                programArt.cancelPending(except: selection.program.current)
                programArt.request(for: selection.program.current, channelID: selection.channel.id)
                onFocus(selection.channel, selection.program)
            }
            .onChange(of: programArt.revision) { _, _ in
                // A lookup landed: refresh the hero for the still-focused channel.
                guard let selection else { return }
                onFocus(selection.channel, selection.program)
            }
        }
    }

    private func card(_ channel: LiveTVChannel) -> some View {
        let program = service.programPair(for: channel)
        return VStack(alignment: .leading, spacing: 16) {
            Button { service.choose(channel, from: .shell) } label: {
                TVHomeIdentityArtwork(identity: TVHomeArtworkResolver.live(channel: channel, program: program, matchup: service.matchupArtwork(for: channel),
                                                           still: programArt.artwork(for: program.current)))
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .frame(width: 350)
            }
            .buttonStyle(TVKyroCardFocusStyle(cornerRadius: KyroLayout.cornerRadius))
            .focused($focused, equals: channel.id)
            .accessibilityLabel([channel.name, program.current?.title].compactMap(\.self).joined(separator: ", "))
            VStack(alignment: .leading, spacing: 2) {
                Text(program.current?.title ?? channel.name)
                    .font(.system(size: 25, weight: .semibold)).foregroundStyle(Color.kyroOnSurface)
                Text(program.current == nil ? channel.category : channel.name)
                    .font(.system(size: 23)).foregroundStyle(KyroTheme.textSecondary)
            }
            .lineLimit(1)
            .accessibilityHidden(true)
        }
        .frame(width: 350)
    }
}

extension TVMarqueeContent {
    /// The hero text for a live channel. Channels have no artwork of their own.
    init(channel: LiveTVChannel, program: LiveTVProgramPair, matchup: TVMatchupArtwork? = nil,
         still: TVProgramArtwork? = nil) {
        var meta = [channel.name]
        if let current = program.current {
            meta.append("Until \(current.endsAt.formatted(date: .omitted, time: .shortened))")
        }
        self.init(id: "live:\(channel.id)", contentId: nil, rowId: TVHomeLiveRow.rowID, eyebrow: "Live Now",
                  title: program.current?.title ?? channel.name, logoUrl: nil, badges: ["LIVE"], metaParts: meta,
                  rating: nil, trailingMetaParts: [], runtimeMetaIndex: meta.count, runtimeText: nil,
                  synopsis: program.current?.summary, backdropUrl: nil, backdropThumbhash: nil,
                  fallbackArtworkUrl: nil, fallbackArtworkThumbhash: nil, baseOverlayData: nil,
                  contentRatingBadge: nil, progressUpdatedAt: nil, prefersLastUsedPlaybackMetadata: false,
                  isEpisode: false, protectsEpisodeImages: false, seriesContextId: nil,
                  seriesContextSeasonNumber: nil)
        homeArtwork = TVHomeArtworkResolver.live(channel: channel, program: program, matchup: matchup, still: still)
    }
}
#endif
