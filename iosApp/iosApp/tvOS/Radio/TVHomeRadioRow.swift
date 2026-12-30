#if os(tvOS)
import SwiftUI

/// Home's Radio row: the station playing now, then favorites, then recently played. It reads the
/// bounded favorite and history lists, never a catalog, and starts playback only on Select.
/// Hidden when there is nothing to show or when Radio's Home row is turned off.
struct TVHomeRadioRow: View {
    static let rowID = "kyro.home.radio"
    static let limit = 14

    let onFocus: (KyroRadioStation, KyroRadioTrack?, Bool) -> Void

    @State private var player = KyroRadioPlayer.shared
    @State private var music = KyroIPTVMusicLibrary.shared
    @State private var rows = KyroTVHomeRows.shared
    @FocusState private var focused: String?

    var body: some View {
        if rows.showsRadio {
            let stations = TVHomeRadioOrder.stations(playing: player.station,
                                                     favorites: music.unifiedFavorites.map(\.station),
                                                     recents: music.combinedRecentStations, limit: Self.limit)
            if !stations.isEmpty {
                let context = KyroRadioStationContext(title: "Radio", stations: stations)
                let sharedLogoStationIDs = TVHomeRadioArtworkPolicy.sharedLogoStationIDs(in: stations)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Radio")
                        .font(.kyroHeadline)
                        .foregroundStyle(Color.kyroOnSurface)
                        .padding(.horizontal, TVScreenLayout.pageHorizontalInset)
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: TVRadioLayout.rowSpacing) {
                            ForEach(stations) { station in
                                let suppressSharedLogo = sharedLogoStationIDs.contains(station.id)
                                TVRadioStationCard(station: station, context: context, focus: $focused,
                                                   focusID: station.id, homeArtwork: true,
                                                   suppressSharedLogo: suppressSharedLogo)
                            }
                        }
                        .padding(.vertical, KyroLayout.Skyline.rowBandCardVerticalPadding)
                    }
                    .contentMargins(.horizontal, TVScreenLayout.pageHorizontalInset, for: .scrollContent)
                    .scrollClipDisabled()
                }
                .focusSection()
                .onChange(of: focused) { _, id in
                    guard let station = stations.first(where: { $0.id == id }) else { return }
                    onFocus(station, player.station?.id == station.id ? player.track : nil,
                            sharedLogoStationIDs.contains(station.id))
                }
                .onChange(of: player.track) { _, track in
                    guard let id = focused, let station = stations.first(where: { $0.id == id }),
                          player.station?.id == station.id else { return }
                    onFocus(station, track, sharedLogoStationIDs.contains(station.id))
                }
            }
        }
    }
}

extension TVMarqueeContent {
    /// The hero text for a radio station. Only what the station or the player actually reports.
    init(station: KyroRadioStation, isPlaying: Bool, track: KyroRadioTrack?, suppressSharedLogo: Bool = false) {
        var meta = [KyroRadioStationPresentation.source(station)]
        let info = KyroRadioTVText.details(station)
        if !info.isEmpty { meta.append(info) }
        let song = isPlaying ? KyroRadioStationPresentation.track(track, station: station) : nil
        let synopsis = song.map { [$0.title, $0.artist].compactMap(\.self).joined(separator: " — ") }
            ?? (station.tags.isEmpty ? nil : station.tags.prefix(5).map(\.capitalized).joined(separator: " · "))
        self.init(id: "radio:\(station.id)", contentId: nil, rowId: TVHomeRadioRow.rowID,
                  eyebrow: isPlaying ? "Playing on Radio" : "Radio",
                  title: KyroRadioStationPresentation.title(station), logoUrl: nil,
                  badges: isPlaying ? ["ON AIR"] : [], metaParts: meta,
                  rating: nil, trailingMetaParts: [], runtimeMetaIndex: meta.count, runtimeText: nil,
                  synopsis: synopsis, backdropUrl: nil, backdropThumbhash: nil,
                  fallbackArtworkUrl: nil, fallbackArtworkThumbhash: nil, baseOverlayData: nil,
                  contentRatingBadge: nil, progressUpdatedAt: nil, prefersLastUsedPlaybackMetadata: false,
                  isEpisode: false, protectsEpisodeImages: false, seriesContextId: nil,
                  seriesContextSeasonNumber: nil)
        homeArtwork = TVHomeArtworkResolver.radio(station: station, track: isPlaying ? track : nil,
                                                  suppressSharedLogo: suppressSharedLogo)
    }
}
#endif
