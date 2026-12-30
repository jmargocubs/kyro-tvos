import Foundation

// Silo Adapter — ORIGIN: derived from Silo Apple networking / APIv2 models.
// LICENSE: AGPL-3.0-or-later (see repository LICENSE + APPSTORE-EXCEPTION.md).
// This file maps Silo wire/legacy shapes into Kyro-owned domain models.
// It is not Kyro product identity.

enum SiloDomainMapping {
    static func mediaKind(from type: String?) -> KyroMediaKind {
        switch type?.lowercased() {
        case "movie": return .movie
        case "series", "show", "tvshow": return .series
        case "episode": return .episode
        case "season": return .season
        case "album", "musicalbum": return .musicAlbum
        case "track", "audio", "song": return .musicTrack
        case "audiobook", "book": return .audiobook
        case "podcast", "podcastseries", "podcastepisode": return .podcast
        case "channel", "live", "livetv": return .liveChannel
        case "collection", "boxset": return .collection
        case "person", "actor": return .person
        default: return .unknown
        }
    }

    static func item(from browse: BrowseItem) -> KyroMediaItem {
        KyroMediaItem(
            id: KyroItemID(rawValue: browse.contentId),
            kind: mediaKind(from: browse.type),
            title: browse.title,
            subtitle: browse.seriesTitle,
            year: browse.year,
            overview: browse.overview,
            posterURL: browse.posterUrl.flatMap(URL.init(string:)),
            backdropURL: browse.backdropUrl.flatMap(URL.init(string:)),
            runtimeMinutes: browse.runtime,
            genres: browse.genres ?? [],
            played: browse.userState?.played ?? false,
            isFavorite: browse.userState?.isFavorite ?? false,
            inWatchlist: browse.userState?.inWatchlist ?? false,
            backendRef: browse.contentId
        )
    }

    static func item(from section: SectionItem) -> KyroMediaItem {
        KyroMediaItem(
            id: KyroItemID(rawValue: section.contentId),
            kind: mediaKind(from: section.type),
            title: section.title,
            subtitle: section.seriesTitle,
            year: section.year,
            overview: section.overview,
            posterURL: section.posterUrl.flatMap(URL.init(string:)),
            backdropURL: section.backdropUrl.flatMap(URL.init(string:)),
            runtimeMinutes: section.runtime,
            genres: section.genres ?? [],
            played: section.userState?.played ?? false,
            isFavorite: section.userState?.isFavorite ?? false,
            inWatchlist: section.userState?.inWatchlist ?? false,
            backendRef: section.contentId
        )
    }

    static func item(from detail: ItemDetail) -> KyroMediaItem {
        KyroMediaItem(
            id: KyroItemID(rawValue: detail.contentId),
            kind: mediaKind(from: detail.type),
            title: detail.title,
            subtitle: detail.tagline,
            year: detail.year,
            overview: detail.overview,
            posterURL: detail.posterUrl.flatMap(URL.init(string:)),
            backdropURL: detail.backdropUrl.flatMap(URL.init(string:)),
            runtimeMinutes: detail.runtime,
            genres: detail.genres ?? [],
            played: detail.userState?.played ?? false,
            isFavorite: detail.userState?.isFavorite ?? false,
            inWatchlist: detail.userState?.inWatchlist ?? false,
            backendRef: detail.contentId
        )
    }

    static func library(from library: Library) -> KyroLibrary {
        KyroLibrary(
            id: KyroLibraryID(rawValue: String(library.id)),
            name: library.name,
            kind: mediaKind(from: library.type),
            itemCount: nil
        )
    }

    static func homeRow(from section: ResolvedSection) -> KyroHomeRow {
        KyroHomeRow(
            id: section.id,
            title: section.title,
            items: section.items.map(item(from:))
        )
    }

    static func authSession(
        user: UserInfo,
        serverURL: String,
        profileID: String?,
        accessTokenPresent: Bool
    ) -> KyroAuthSession {
        KyroAuthSession(
            serverURL: serverURL,
            serverKind: .silo,
            userID: user.id,
            username: user.username,
            isAdmin: user.isAdmin ?? false,
            profileID: profileID,
            accessTokenPresent: accessTokenPresent
        )
    }

    static func season(from season: Season, seriesID: KyroItemID) -> KyroSeasonSummary {
        let name: String = {
            if season.isSpecials == true || season.seasonNumber == 0 {
                return season.title ?? "Specials"
            }
            return season.title ?? "Season \(season.seasonNumber)"
        }()
        return KyroSeasonSummary(
            id: KyroItemID(rawValue: season.contentId),
            seriesID: seriesID,
            seasonNumber: season.seasonNumber,
            name: name,
            episodeCount: season.episodeCount,
            posterURL: season.posterUrl.flatMap(URL.init(string:))
        )
    }

    static func episode(from episode: EpisodeListItem, seriesID: KyroItemID) -> KyroEpisode {
        KyroEpisode(
            id: KyroItemID(rawValue: episode.contentId),
            seriesID: seriesID,
            seriesTitle: nil,
            seasonNumber: episode.seasonNumber,
            episodeNumber: episode.episodeNumber,
            title: episode.title ?? "Episode \(episode.episodeNumber)",
            overview: episode.overview,
            runtimeMinutes: episode.runtime,
            posterURL: episode.stillUrl.flatMap(URL.init(string:)),
            positionSeconds: episode.userData?.positionSeconds,
            durationSeconds: episode.userData?.durationSeconds,
            played: episode.userData?.played ?? false
        )
    }

    static func watchDetail(from detail: WatchDetail) -> KyroWatchDetail {
        let preferredFile = detail.versions.first
        return KyroWatchDetail(
            itemID: KyroItemID(rawValue: detail.contentId),
            title: detail.title,
            streamURL: nil, // Stream URL comes from the Silo playback-session path
            startPositionSeconds: detail.userData?.positionSeconds ?? 0,
            runtimeSeconds: detail.userData?.durationSeconds ?? preferredFile?.duration,
            mediaSourceID: preferredFile.map { String($0.fileId) }
        )
    }
}
