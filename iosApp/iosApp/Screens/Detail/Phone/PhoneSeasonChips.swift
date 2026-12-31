#if !os(tvOS)
import SwiftUI

/// Horizontal scroll of season chips for the phone series detail page.
/// Selected = filled white capsule with dark text; unselected =
/// outlined transparent capsule. The Mac shows each season as a poster card
/// with its name and episode count, the selected one outlined.
struct PhoneSeasonChips: View {
    let seasons: [KyroSeasonSummary]
    let selected: KyroSeasonSummary?
    let onSelect: (KyroSeasonSummary) -> Void
    var onSetWatched: ((KyroSeasonSummary, Bool) -> Void)? = nil
    var isUpdatingWatched = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: Self.itemAlignment, spacing: Self.itemSpacing) {
                    ForEach(seasons) { season in
                        #if os(macOS)
                        posterCard(for: season)
                            .id(season.id)
                        #else
                        chip(for: season)
                            .id(season.id)
                        #endif
                    }
                }
                .padding(.horizontal, KyroLayout.safePadding)
                .padding(.vertical, 4)
            }
            .onAppear {
                scrollToSelection(selected?.id, using: proxy, animated: false)
            }
            .onChange(of: selected?.id) { _, newId in
                scrollToSelection(newId, using: proxy, animated: !reduceMotion)
            }
        }
    }

    private func scrollToSelection(
        _ id: String?,
        using proxy: ScrollViewProxy,
        animated: Bool
    ) {
        guard let id else { return }
        if animated {
            withAnimation(.easeOut(duration: KyroLayout.fastDuration)) {
                proxy.scrollTo(id, anchor: .center)
            }
        } else {
            proxy.scrollTo(id, anchor: .center)
        }
    }

    /// Poster cards share a top edge; chips keep their centred default.
    private static var itemAlignment: VerticalAlignment {
        #if os(macOS)
        .top
        #else
        .center
        #endif
    }

    private static var itemSpacing: CGFloat {
        #if os(macOS)
        KyroLayout.spacing
        #else
        8
        #endif
    }

    @ViewBuilder
    private func watchedMenu(for season: KyroSeasonSummary) -> some View {
        if let onSetWatched {
            Button {
                onSetWatched(season, !(season.userData?.played ?? false))
            } label: {
                Label(
                    season.userData?.played == true ? "Mark Season Unwatched" : "Mark Season Watched",
                    systemImage: season.userData?.played == true ? "circle" : "checkmark.circle"
                )
            }
            .disabled(isUpdatingWatched || season.episodeCount == 0)
        }
    }

    #if os(macOS)
    private func posterCard(for season: KyroSeasonSummary) -> some View {
        let isSelected = selected?.id == season.id
        let width = KyroLayout.macSeasonCardWidth
        let size = CGSize(width: width, height: width * 1.5)
        let shape = RoundedRectangle(cornerRadius: KyroLayout.cornerRadius, style: .continuous)
        return Button {
            onSelect(season)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Group {
                    if let url = season.posterUrl, !url.isEmpty {
                        AsyncImageView(
                            url: url,
                            thumbhash: season.posterThumbhash,
                            targetSize: size,
                            contentMode: .fill
                        )
                    } else {
                        Color.kyroSurfaceElevated
                            .overlay {
                                Image(systemName: "tv")
                                    .font(.title2)
                                    .foregroundStyle(Color.kyroSecondaryText)
                            }
                    }
                }
                .frame(width: size.width, height: size.height)
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(
                        isSelected ? Color.kyroPrimary : Color.clear,
                        lineWidth: KyroLayout.macHeroSelectionRingWidth
                    )
                }
                .overlay(alignment: .topTrailing) {
                    if season.userData?.played == true {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white, .black.opacity(0.8))
                            .shadow(color: .black.opacity(0.5), radius: 3)
                            .padding(6)
                            .accessibilityHidden(true)
                    }
                }

                Text(label(for: season))
                    .font(.kyroCardTitle)
                    .foregroundStyle(Color.kyroOnSurface)
                    .lineLimit(1)
                Text(season.episodeCount == 1 ? "1 episode" : "\(season.episodeCount) episodes")
                    .font(.kyroCardMetadata)
                    .foregroundStyle(Color.kyroSecondaryText)
                    .lineLimit(1)
            }
            .frame(width: size.width, alignment: .leading)
            .opacity(isSelected ? 1 : KyroLayout.macSeasonUnselectedOpacity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.kyroFlat)
        .accessibilityLabel(label(for: season))
        .accessibilityValue(season.userData?.played == true ? "Watched" : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .contextMenu { watchedMenu(for: season) }
    }
    #endif

    private func chip(for season: KyroSeasonSummary) -> some View {
        let isSelected = selected?.id == season.id
        return Button {
            onSelect(season)
        } label: {
            Text(label(for: season))
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .contextMenu { watchedMenu(for: season) }
        .foregroundStyle(isSelected ? Color.black : Color.white)
        .background(
            Group {
                if isSelected {
                    Capsule().fill(Color.white)
                } else {
                    Capsule()
                        .fill(Color.white.opacity(0.06))
                        .overlay(
                            Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1)
                        )
                }
            }
            .padding(.vertical, 4)
        )
        .buttonStyle(.plain)
    }

    private func label(for season: KyroSeasonSummary) -> String {
        if let title = season.title, !title.isEmpty { return title }
        if season.seasonNumber == 0 { return "Specials" }
        return "Season \(season.seasonNumber)"
    }
}
#endif
