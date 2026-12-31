import Foundation

// Maps clean-room Silo wire models (OpenAPI `/api/v2`) into Kyro domain types.
// LICENSE note: speaking Silo's public HTTP contract is fine; this file does not
// copy Silo Apple client expression. Older BrowseItem/APIv2* mappers lived here
// while the adapter still called SiloAPI — removed in the catalog-transport slice.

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
        case "collection", "boxset", "box_set": return .collection
        case "person", "actor": return .person
        default: return .unknown
        }
    }

    static func item(from card: SiloWireCatalogItem) -> KyroMediaItem {
        let seriesTitle = card.seriesTitle
        return KyroMediaItem(
            id: KyroItemID(rawValue: card.contentId),
            kind: mediaKind(from: card.type),
            title: card.title,
            subtitle: seriesTitle,
            year: card.year,
            overview: card.overview,
            posterURL: url(card.posterUrl) ?? url(card.stillUrl),
            backdropURL: url(card.backdropUrl),
            posterThumbhash: card.posterThumbhash,
            backdropThumbhash: card.backdropThumbhash,
            runtimeMinutes: card.runtime,
            genres: card.genres ?? [],
            contentRating: card.contentRating,
            ratingImdb: card.ratingImdb,
            ratingTmdb: card.ratingTmdb,
            ratingRtCritic: card.ratingRtCritic,
            ratingRtAudience: card.ratingRtAudience,
            overlay: techOverlay(from: card.overlaySummary),
            played: card.userState?.played ?? card.userData?.played ?? false,
            isFavorite: card.userState?.isFavorite ?? false,
            inWatchlist: card.userState?.inWatchlist ?? false,
            backendRef: card.contentId,
            seriesID: card.seriesId.map(KyroItemID.init(rawValue:)),
            seriesTitle: seriesTitle,
            seasonNumber: card.seasonNumber,
            episodeNumber: card.episodeNumber,
            positionSeconds: card.positionSeconds ?? card.userData?.positionSeconds,
            durationSeconds: card.durationSeconds ?? card.userData?.durationSeconds,
            progressUpdatedAt: card.progressUpdatedAt
        )
    }

    /// Maps a transitional catalog list page into Kyro items + paging handles.
    static func catalogListPage(from page: CatalogListPage) -> KyroCatalogListPage {
        KyroCatalogListPage(
            items: page.response.items.map(item(from:)),
            total: page.response.total,
            totalExact: page.response.totalExact,
            hasMore: page.continuation != nil || (page.response.hasMore ?? false),
            continuation: page.continuation,
            startsOver: page.startsOver,
            auth: page.auth
        )
    }

    /// Maps a transitional `BrowseItem` (catalog transport / cache) into a clean-room card.
    static func item(from browse: BrowseItem) -> KyroMediaItem {
        let seriesTitle = browse.seriesTitle
        return KyroMediaItem(
            id: KyroItemID(rawValue: browse.contentId),
            kind: mediaKind(from: browse.type),
            title: browse.title,
            subtitle: seriesTitle,
            year: browse.year,
            overview: browse.overview,
            posterURL: url(browse.posterUrl),
            backdropURL: url(browse.backdropUrl),
            posterThumbhash: browse.posterThumbhash,
            backdropThumbhash: browse.backdropThumbhash,
            runtimeMinutes: browse.runtime,
            genres: browse.genres ?? [],
            contentRating: browse.contentRating,
            ratingImdb: browse.ratingImdb,
            ratingTmdb: browse.ratingTmdb,
            ratingRtCritic: browse.ratingRtCritic,
            ratingRtAudience: browse.ratingRtAudience,
            overlay: techOverlay(from: browse.overlaySummary),
            played: browse.userState?.played ?? false,
            isFavorite: browse.userState?.isFavorite ?? false,
            inWatchlist: browse.userState?.inWatchlist ?? false,
            backendRef: browse.contentId,
            seriesID: browse.seriesId.map(KyroItemID.init(rawValue:)),
            seriesTitle: seriesTitle,
            seasonNumber: browse.seasonNumber,
            episodeNumber: browse.episodeNumber,
            positionSeconds: browse.positionSeconds,
            durationSeconds: browse.durationSeconds,
            progressUpdatedAt: browse.progressUpdatedAt,
            posterIsEpisodeStill: browse.posterIsEpisodeStill,
            showStatus: browse.showStatus,
            lastAirDate: browse.lastAirDate
        )
    }

    /// Maps a clean-room library wire row into the transitional `Library` UI model.
    static func legacyLibrary(from library: SiloWireUserLibrary) throws -> Library {
        guard let number = Int(library.id), number > 0, String(number) == library.id else {
            throw MediaServerClientError.underlying("unsupported library id \(library.id)")
        }
        return Library(
            id: number,
            name: library.name,
            type: library.type,
            sortOrder: library.sortOrder,
            posterUrl: library.posterUrl
        )
    }

    static func librariesResponse(from rows: [SiloWireUserLibrary]) throws -> LibrariesResponse {
        LibrariesResponse(libraries: try rows.map(legacyLibrary(from:)))
    }

    static func techOverlay(from summary: OverlaySummary?) -> KyroTechOverlay? {
        guard let summary else { return nil }
        return KyroTechOverlay(
            resolution: summary.resolution,
            hdr: summary.hdr,
            audio: summary.audio,
            audioChannels: summary.audioChannels,
            videoCodec: summary.videoCodec,
            container: summary.container,
            aspectRatio: summary.aspectRatio,
            releaseType: summary.releaseType,
            edition: summary.edition,
            multiAudio: summary.multiAudio,
            multiSub: summary.multiSub
        )
    }

    static func techOverlay(from summary: SiloWireOverlaySummary?) -> KyroTechOverlay? {
        guard let summary else { return nil }
        return KyroTechOverlay(
            resolution: summary.resolution,
            hdr: summary.hdr,
            audio: summary.audio,
            audioChannels: summary.audioChannels,
            videoCodec: summary.videoCodec,
            container: summary.container,
            aspectRatio: summary.aspectRatio,
            releaseType: summary.releaseType,
            edition: summary.edition,
            multiAudio: summary.multiAudio,
            multiSub: summary.multiSub
        )
    }

    static func item(from detail: SiloWireCatalogItemDetail) -> KyroMediaItem {
        KyroMediaItem(
            id: KyroItemID(rawValue: detail.contentId),
            kind: mediaKind(from: detail.type),
            title: detail.title,
            subtitle: detail.tagline,
            year: detail.year,
            overview: detail.overview,
            posterURL: url(detail.posterUrl),
            backdropURL: url(detail.backdropUrl),
            runtimeMinutes: detail.runtime,
            genres: detail.genres ?? [],
            played: detail.userState?.played ?? false,
            isFavorite: detail.userState?.isFavorite ?? false,
            inWatchlist: detail.userState?.inWatchlist ?? false,
            backendRef: detail.contentId
        )
    }

    static func library(from library: SiloWireUserLibrary) -> KyroLibrary {
        KyroLibrary(
            id: KyroLibraryID(rawValue: library.id),
            name: library.name,
            kind: mediaKind(from: library.type),
            itemCount: nil
        )
    }

    static func homeRow(from section: SiloWireHomeSection) -> KyroHomeRow {
        KyroHomeRow(
            id: section.id,
            title: section.title,
            sectionType: section.sectionType ?? "",
            featured: section.featured,
            itemLimit: section.itemLimit,
            totalCount: section.totalCount,
            isCustom: section.isCustom,
            customized: section.customized,
            titleKey: section.titleKey,
            titleArgs: section.titleArgs,
            collections: [],
            items: section.items.map(item(from:))
        )
    }

    /// Maps a transitional section card into a clean-room catalog card.
    static func item(from sectionItem: SectionItem) -> KyroMediaItem {
        KyroMediaItem(
            id: KyroItemID(rawValue: sectionItem.contentId),
            kind: mediaKind(from: sectionItem.type),
            title: sectionItem.title,
            subtitle: sectionItem.seriesTitle,
            year: sectionItem.year,
            overview: sectionItem.overview,
            posterURL: url(sectionItem.posterUrl),
            backdropURL: url(sectionItem.backdropUrl),
            logoURL: url(sectionItem.logoUrl),
            posterThumbhash: sectionItem.posterThumbhash,
            backdropThumbhash: sectionItem.backdropThumbhash,
            runtimeMinutes: sectionItem.runtime,
            genres: sectionItem.genres ?? [],
            contentRating: sectionItem.contentRating,
            ratingImdb: sectionItem.ratingImdb,
            ratingTmdb: sectionItem.ratingTmdb,
            ratingRtCritic: sectionItem.ratingRtCritic,
            ratingRtAudience: sectionItem.ratingRtAudience,
            overlay: techOverlay(from: sectionItem.overlaySummary),
            played: sectionItem.userState?.played ?? false,
            isFavorite: sectionItem.userState?.isFavorite ?? false,
            inWatchlist: sectionItem.userState?.inWatchlist ?? false,
            backendRef: sectionItem.contentId,
            seriesID: sectionItem.seriesId.map(KyroItemID.init(rawValue:)),
            seriesTitle: sectionItem.seriesTitle,
            seasonNumber: sectionItem.seasonNumber,
            episodeNumber: sectionItem.episodeNumber,
            positionSeconds: sectionItem.positionSeconds,
            durationSeconds: sectionItem.durationSeconds,
            progressUpdatedAt: sectionItem.progressUpdatedAt,
            posterIsEpisodeStill: sectionItem.posterIsEpisodeStill,
            showStatus: sectionItem.showStatus
        )
    }

    /// Cache / prefetcher hydration: `ResolvedSection` → clean-room home row.
    /// tvOS `ResolvedSection` has no titleKey/titleArgs/collections (platform).
    static func homeRow(from section: ResolvedSection) -> KyroHomeRow {
        KyroHomeRow(
            id: section.id,
            title: section.title,
            sectionType: section.sectionType,
            featured: section.featured,
            itemLimit: section.itemLimit,
            totalCount: section.totalCount,
            isCustom: section.isCustom,
            customized: section.customized,
            titleKey: nil,
            titleArgs: nil,
            collections: [],
            items: section.items.map(item(from:))
        )
    }

    /// Search page mapped to Kyro items + optional continuation cursor.
    static func searchPage(from page: SiloWireCatalogSearchPage) -> (
        items: [KyroMediaItem],
        cursor: String?,
        total: Int?,
        totalExact: Bool
    ) {
        let cursor: String? = {
            guard let pageInfo = page.page, pageInfo.hasMore else { return nil }
            return pageInfo.nextCursor
        }()
        return (
            page.items.map(item(from:)),
            cursor,
            page.total,
            page.totalExact != false
        )
    }

    static func authSession(
        account: SiloWireAccount,
        serverURL: String,
        profileID: String?,
        accessTokenPresent: Bool
    ) -> KyroAuthSession {
        KyroAuthSession(
            serverURL: serverURL,
            serverKind: .silo,
            userID: account.id,
            username: account.username,
            isAdmin: account.role?.lowercased() == "admin",
            profileID: profileID,
            accessTokenPresent: accessTokenPresent
        )
    }

    static func season(from season: SiloWireSeason, seriesID: KyroItemID) -> KyroSeasonSummary {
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
            posterURL: url(season.posterUrl)
        )
    }

    static func episode(from episode: SiloWireEpisode, seriesID: KyroItemID) -> KyroEpisode {
        KyroEpisode(
            id: KyroItemID(rawValue: episode.contentId),
            seriesID: seriesID,
            seriesTitle: nil,
            seasonNumber: episode.seasonNumber,
            episodeNumber: episode.episodeNumber,
            title: episode.title ?? "Episode \(episode.episodeNumber)",
            overview: episode.overview,
            runtimeMinutes: episode.runtime,
            posterURL: url(episode.stillUrl),
            positionSeconds: episode.userData?.positionSeconds,
            durationSeconds: episode.userData?.durationSeconds,
            played: episode.userData?.played ?? false
        )
    }

    static func watchDetail(from detail: SiloWireWatchDetail) -> KyroWatchDetail {
        let preferred = detail.versions.first
        return KyroWatchDetail(
            itemID: KyroItemID(rawValue: detail.contentId),
            title: detail.title,
            streamURL: nil,
            startPositionSeconds: detail.userData?.positionSeconds ?? 0,
            runtimeSeconds: detail.userData?.durationSeconds
                ?? preferred?.durationSeconds.map(Double.init),
            mediaSourceID: preferred?.fileId
        )
    }

    /// Maps a transitional catalog `ItemDetail` document into the clean-room
    /// detail model Detail VM/UI store. Nested Silo DTOs pass through.
    /// tvOS `ItemDetail` omits series/season parent artwork and `userRating`.
    static func itemDetail(from detail: ItemDetail) -> KyroItemDetail {
        let state = detail.userState
        return KyroItemDetail(
            id: KyroItemID(rawValue: detail.contentId),
            kind: mediaKind(from: detail.type),
            mediaTypeKey: detail.type,
            status: detail.status,
            title: detail.title,
            sortTitle: detail.sortTitle,
            originalTitle: detail.originalTitle,
            originalLanguage: detail.originalLanguage,
            showStatus: detail.showStatus,
            year: detail.year,
            overview: detail.overview,
            tagline: detail.tagline,
            runtime: detail.runtime,
            contentRating: detail.contentRating,
            advisoryAge: detail.advisoryAge,
            advisorySource: detail.advisorySource,
            genres: detail.genres,
            ratingImdb: detail.ratingImdb,
            ratingTmdb: detail.ratingTmdb,
            ratingRtCritic: detail.ratingRtCritic,
            ratingRtAudience: detail.ratingRtAudience,
            ratings: detail.ratings,
            imdbId: detail.imdbId,
            tmdbId: detail.tmdbId,
            tvdbId: detail.tvdbId,
            cast: detail.cast,
            crew: detail.crew,
            studios: detail.studios,
            networks: detail.networks,
            countries: detail.countries,
            releaseDate: detail.releaseDate,
            firstAirDate: detail.firstAirDate,
            lastAirDate: detail.lastAirDate,
            posterIsEpisodeStill: detail.posterIsEpisodeStill,
            backdropIsEpisodeStill: detail.backdropIsEpisodeStill,
            posterURL: url(detail.posterUrl),
            posterThumbhash: detail.posterThumbhash,
            backdropURL: url(detail.backdropUrl),
            backdropThumbhash: detail.backdropThumbhash,
            logoURL: url(detail.logoUrl),
            seasonCount: detail.seasonCount,
            seriesID: detail.seriesId.map(KyroItemID.init(rawValue:)),
            seriesTitle: detail.seriesTitle,
            seasonNumber: detail.seasonNumber,
            episodeNumber: detail.episodeNumber,
            episodeCount: detail.episodeCount,
            airDate: detail.airDate,
            isSpecials: detail.isSpecials,
            userData: detail.userData,
            versions: detail.versions,
            playbackVariants: detail.playbackVariants,
            subtitles: detail.subtitles,
            intro: detail.intro,
            credits: detail.credits,
            effectiveSubtitleLanguage: detail.effectiveSubtitleLanguage,
            hasWatchDetailSubtitlePolicy: detail.hasWatchDetailSubtitlePolicy,
            effectiveSubtitleMode: detail.effectiveSubtitleMode,
            effectiveShowForcedSubtitles: detail.effectiveShowForcedSubtitles,
            effectiveSubtitleTrackSignature: detail.effectiveSubtitleTrackSignature,
            overlaySummary: detail.overlaySummary,
            audiobook: detail.audiobook,
            pendingTranslationLanguage: detail.pendingTranslationLanguage,
            videos: detail.videos,
            extras: detail.extras,
            machineTranslatedFields: detail.machineTranslatedFields,
            themes: detail.themes,
            played: state?.played ?? detail.userData?.played ?? false,
            isFavorite: state?.isFavorite ?? false,
            inWatchlist: state?.inWatchlist ?? false,
            hasUserState: state != nil
        )
    }

    /// Reverse bridge for ResponseCache writes and leftover Detail→Control
    /// / Downloads handoffs that still require `ItemDetail`.
    static func itemDetailDocument(from detail: KyroItemDetail) -> ItemDetail {
        ItemDetail(kyro: detail)
    }

    private static func url(_ string: String?) -> URL? {
        string.flatMap(URL.init(string:))
    }
}

extension ItemDetail {
    /// Rebuild a transitional catalog document from a clean-room detail.
    /// Drops Kyro-only parent-artwork / userRating fields absent on tvOS.
    init(kyro detail: KyroItemDetail) {
        self.init(
            contentId: detail.contentId,
            type: detail.mediaTypeKey,
            status: detail.status,
            title: detail.title,
            sortTitle: detail.sortTitle,
            originalTitle: detail.originalTitle,
            originalLanguage: detail.originalLanguage,
            showStatus: detail.showStatus,
            year: detail.year,
            overview: detail.overview,
            tagline: detail.tagline,
            runtime: detail.runtime,
            contentRating: detail.contentRating,
            advisoryAge: detail.advisoryAge,
            advisorySource: detail.advisorySource,
            genres: detail.genres,
            ratingImdb: detail.ratingImdb,
            ratingTmdb: detail.ratingTmdb,
            ratingRtCritic: detail.ratingRtCritic,
            ratingRtAudience: detail.ratingRtAudience,
            ratings: detail.ratings,
            imdbId: detail.imdbId,
            tmdbId: detail.tmdbId,
            tvdbId: detail.tvdbId,
            cast: detail.cast,
            crew: detail.crew,
            studios: detail.studios,
            networks: detail.networks,
            countries: detail.countries,
            releaseDate: detail.releaseDate,
            firstAirDate: detail.firstAirDate,
            lastAirDate: detail.lastAirDate,
            posterIsEpisodeStill: detail.posterIsEpisodeStill,
            backdropIsEpisodeStill: detail.backdropIsEpisodeStill,
            posterUrl: detail.posterUrl,
            posterThumbhash: detail.posterThumbhash,
            backdropUrl: detail.backdropUrl,
            backdropThumbhash: detail.backdropThumbhash,
            logoUrl: detail.logoUrl,
            seasonCount: detail.seasonCount,
            seriesId: detail.seriesId,
            seriesTitle: detail.seriesTitle,
            seasonNumber: detail.seasonNumber,
            episodeNumber: detail.episodeNumber,
            episodeCount: detail.episodeCount,
            airDate: detail.airDate,
            isSpecials: detail.isSpecials,
            userData: detail.userData,
            versions: detail.versions,
            playbackVariants: detail.playbackVariants,
            subtitles: detail.subtitles,
            intro: detail.intro,
            credits: detail.credits,
            effectiveSubtitleLanguage: detail.effectiveSubtitleLanguage,
            hasWatchDetailSubtitlePolicy: detail.hasWatchDetailSubtitlePolicy,
            effectiveSubtitleMode: detail.effectiveSubtitleMode,
            effectiveShowForcedSubtitles: detail.effectiveShowForcedSubtitles,
            effectiveSubtitleTrackSignature: detail.effectiveSubtitleTrackSignature,
            overlaySummary: detail.overlaySummary,
            audiobook: detail.audiobook,
            pendingTranslationLanguage: detail.pendingTranslationLanguage,
            videos: detail.videos,
            extras: detail.extras,
            userState: detail.hasUserState ? detail.userState : nil,
            machineTranslatedFields: detail.machineTranslatedFields,
            themes: detail.themes
        )
    }
}
