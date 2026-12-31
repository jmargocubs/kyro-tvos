import Foundation

// Maps clean-room Silo wire models (OpenAPI `/api/v2`) into Kyro domain types.
// LICENSE note: speaking Silo's public HTTP contract is fine; this file does not
// copy Silo Apple client expression. Older BrowseItem/APIv2* mappers lived here
// while the adapter still called SiloAPI — removed in the catalog-transport slice.

enum SiloDomainMapping {
    static func mediaKind(from type: String?) -> KyroMediaKind {
        let normalized = type?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        switch normalized {
        case "movie", "movies": return .movie
        case "series", "show", "shows", "tv", "tvshows", "tvshow": return .series
        case "episode", "episodes": return .episode
        case "season", "seasons": return .season
        case "album", "musicalbum": return .musicAlbum
        case "track", "audio", "song": return .musicTrack
        case "audiobook", "audiobooks", "book", "books": return .audiobook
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
            logoURL: url(card.logoUrl),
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
            progressUpdatedAt: card.progressUpdatedAt,
            posterIsEpisodeStill: card.posterIsEpisodeStill,
            backdropIsEpisodeStill: card.backdropIsEpisodeStill,
            pendingTranslationLanguage: card.pendingTranslationLanguage,
            machineTranslatedFields: card.machineTranslatedFields,
            showStatus: card.showStatus,
            lastAirDate: card.lastAirDate
        )
    }

    /// Maps an OpenAPI catalog page result into Kyro items + paging handles.
    /// `APIv2CatalogPage` decodes ``SiloWireCatalogItem``; mapping happens here
    /// so app/transport boundaries speak Kyro only.
    static func catalogListPage(
        from result: APIv2CatalogResult,
        startsOver: Bool = false
    ) -> KyroCatalogListPage {
        let page = result.value
        return KyroCatalogListPage(
            items: page.items.map(item(from:)),
            total: page.total,
            totalExact: page.totalExact,
            hasMore: result.continuation != nil || page.page.hasMore,
            continuation: result.continuation,
            startsOver: startsOver,
            auth: result.auth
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
            overlay: browse.overlaySummary,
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
            backdropIsEpisodeStill: browse.backdropIsEpisodeStill,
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

    static func techOverlay(from summary: APIv2CatalogRead.CatalogItemOverlay) -> KyroTechOverlay {
        KyroTechOverlay(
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
        // Mirror former `SectionsResponse` gating: strip cards whose type is
        // not a supported Apple library leaf (ebook/manga/music/…).
        let kept = section.items.filter { SiloMediaType.isSupportedSectionItem($0.type) }
        return KyroHomeRow(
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
            items: kept.map(item(from:))
        )
    }

    /// Home / library / Discover shelves → Kyro rows (unsupported types stripped).
    static func homeRows(from sections: [SiloWireHomeSection]) -> [KyroHomeRow] {
        sections.map(homeRow(from:))
    }

    static func homeRows(from response: SiloWireHomeSectionsResponse) -> [KyroHomeRow] {
        homeRows(from: response.sections)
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
            overlay: sectionItem.overlaySummary,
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
            backdropIsEpisodeStill: sectionItem.backdropIsEpisodeStill,
            pendingTranslationLanguage: sectionItem.pendingTranslationLanguage,
            machineTranslatedFields: sectionItem.machineTranslatedFields,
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
            title: season.title,
            episodeCount: season.episodeCount ?? 0,
            isSpecials: season.isSpecials,
            posterURL: url(season.posterUrl)
        )
    }

    /// OpenAPI `Catalog` season → clean-room `KyroSeasonSummary`.
    static func season(
        from value: APIv2CatalogRead.Season,
        seriesID: KyroItemID
    ) throws -> KyroSeasonSummary {
        let seasonNumber = try catalogLegacyInt(value.seasonNumber)
        let isSpecials = value.isSpecials
        let name: String = {
            if isSpecials == true || seasonNumber == 0 {
                return value.title.isEmpty ? "Specials" : value.title
            }
            return value.title.isEmpty ? "Season \(seasonNumber)" : value.title
        }()
        return KyroSeasonSummary(
            id: KyroItemID(rawValue: value.contentId),
            seriesID: seriesID,
            seasonNumber: seasonNumber,
            name: name,
            title: value.title,
            overview: value.overview,
            airDate: value.airDate,
            episodeCount: try catalogLegacyInt(value.episodeCount),
            isSpecials: isSpecials,
            posterURL: url(value.posterUrl),
            posterThumbhash: value.posterThumbhash,
            userData: try value.userData.map { try seasonUserData(from: $0) },
            machineTranslatedFields: value.machineTranslatedFields
        )
    }

    static func episode(from episode: SiloWireEpisode, seriesID: KyroItemID) -> KyroEpisode {
        let userData = episode.userData.map {
            KyroLeafItemUserData(
                played: $0.played ?? false,
                isInProgress: nil,
                positionSeconds: $0.positionSeconds,
                durationSeconds: $0.durationSeconds,
                lastFileId: nil,
                lastResolution: nil
            )
        }
        return KyroEpisode(
            id: KyroItemID(rawValue: episode.contentId),
            seriesID: seriesID,
            seriesTitle: nil,
            seasonNumber: episode.seasonNumber,
            episodeNumber: episode.episodeNumber,
            title: episode.title ?? "Episode \(episode.episodeNumber)",
            overview: episode.overview,
            runtimeMinutes: episode.runtime,
            posterURL: url(episode.stillUrl),
            userData: userData
        )
    }

    /// OpenAPI `Catalog` episode → clean-room `KyroEpisode`.
    static func episode(
        from value: APIv2CatalogRead.Episode,
        seriesID: KyroItemID
    ) throws -> KyroEpisode {
        let episodeNumber = try catalogLegacyInt(value.episodeNumber)
        return KyroEpisode(
            id: KyroItemID(rawValue: value.contentId),
            seriesID: seriesID,
            seriesTitle: nil,
            seasonNumber: try catalogLegacyInt(value.seasonNumber),
            episodeNumber: episodeNumber,
            title: value.title.isEmpty ? "Episode \(episodeNumber)" : value.title,
            overview: value.overview,
            airDate: value.airDate,
            runtimeMinutes: try catalogLegacyInt(value.runtime),
            imdbId: value.imdbId,
            tmdbId: value.tmdbId,
            tvdbId: value.tvdbId,
            stillIsEpisodeStill: value.stillIsEpisodeStill,
            posterURL: url(value.stillUrl),
            stillThumbhash: value.stillThumbhash,
            userData: try value.userData.map { try leafItemUserData(from: $0) },
            files: try value.files.map { try $0.map { try episodeFile(from: $0) } },
            machineTranslatedFields: value.machineTranslatedFields,
            pendingTranslationLanguage: value.pendingTranslationLanguage
        )
    }

    static func watchDetail(from detail: SiloWireWatchDetail) -> KyroWatchDetail {
        let preferred = detail.versions.first
        let userData = detail.userData.map {
            KyroLeafItemUserData(
                played: $0.played ?? false,
                positionSeconds: $0.positionSeconds,
                durationSeconds: $0.durationSeconds
            )
        }
        return KyroWatchDetail(
            itemID: KyroItemID(rawValue: detail.contentId),
            title: detail.title,
            userData: userData,
            mediaSourceID: preferred?.fileId
        )
    }

    /// OpenAPI `WatchDetail` → clean-room `KyroWatchDetail`.
    static func watchDetail(from value: APIv2CatalogRead.WatchDetail) throws -> KyroWatchDetail {
        let versions = try value.versions.map { try fileVersion(from: $0) }
        return KyroWatchDetail(
            itemID: KyroItemID(rawValue: value.contentId),
            mediaTypeKey: value.type,
            title: value.title,
            year: value.year,
            overview: value.overview,
            versions: versions,
            subtitles: value.subtitles.map { subtitleInfoBasic(from: $0) },
            intro: value.intro.map { timeRange(from: $0) },
            credits: value.credits.map { timeRange(from: $0) },
            recap: value.recap.map { timeRange(from: $0) },
            userData: try value.userData.map { try leafItemUserData(from: $0) },
            seriesID: value.seriesId.map(KyroItemID.init(rawValue:)),
            seriesTitle: value.seriesTitle,
            seasonNumber: value.seasonNumber,
            episodeNumber: value.episodeNumber,
            effectiveSubtitleLanguage: value.effectiveSubtitleLanguage,
            effectiveSubtitleMode: value.effectiveSubtitleMode,
            effectiveShowForcedSubtitles: value.effectiveShowForcedSubtitles,
            effectiveSubtitleTrackSignature: value.effectiveSubtitleTrackSignature.map {
                subtitleTrackSignature(from: $0)
            },
            mediaSourceID: versions.first.map { String($0.fileId) }
        )
    }

    /// OpenAPI `CatalogItemDetail` → clean-room `KyroItemDetail`.
    static func itemDetail(from value: APIv2CatalogRead.CatalogItemDetail) throws -> KyroItemDetail {
        let state = value.userState
        return KyroItemDetail(
            id: KyroItemID(rawValue: value.contentId),
            kind: mediaKind(from: value.type),
            mediaTypeKey: value.type,
            status: value.status,
            title: value.title,
            sortTitle: value.sortTitle,
            originalTitle: value.originalTitle,
            originalLanguage: value.originalLanguage,
            showStatus: value.showStatus,
            year: try value.year.map { try catalogLegacyInt($0) },
            overview: value.overview,
            tagline: value.tagline,
            runtime: try value.runtime.map { try catalogLegacyInt($0) },
            contentRating: value.contentRating,
            advisoryAge: try value.advisoryAge.map { try catalogLegacyInt($0) },
            advisorySource: value.advisorySource,
            genres: value.genres,
            ratingImdb: value.ratingImdb,
            ratingTmdb: value.ratingTmdb,
            ratingRtCritic: try value.ratingRtCritic.map { try catalogLegacyInt($0) },
            ratingRtAudience: try value.ratingRtAudience.map { try catalogLegacyInt($0) },
            ratings: value.ratings?.map {
                DisplayRating(source: $0.source, name: $0.name, score: $0.score, display: $0.display)
            },
            imdbId: value.imdbId,
            tmdbId: value.tmdbId,
            tvdbId: value.tvdbId,
            cast: try value.cast.map { try castMember(from: $0) },
            crew: value.crew.map { crewMember(from: $0) },
            studios: value.studios,
            networks: value.networks,
            countries: value.countries,
            releaseDate: value.releaseDate,
            firstAirDate: value.firstAirDate,
            lastAirDate: value.lastAirDate,
            posterIsEpisodeStill: value.posterIsEpisodeStill,
            backdropIsEpisodeStill: value.backdropIsEpisodeStill,
            posterURL: url(value.posterUrl),
            posterThumbhash: value.posterThumbhash,
            backdropURL: url(value.backdropUrl),
            backdropThumbhash: value.backdropThumbhash,
            logoURL: url(value.logoUrl),
            seasonCount: try value.seasonCount.map { try catalogLegacyInt($0) },
            seriesID: value.seriesId.map(KyroItemID.init(rawValue:)),
            seriesTitle: value.seriesTitle,
            seasonNumber: try value.seasonNumber.map { try catalogLegacyInt($0) },
            episodeNumber: try value.episodeNumber.map { try catalogLegacyInt($0) },
            episodeCount: try value.episodeCount.map { try catalogLegacyInt($0) },
            airDate: value.airDate,
            isSpecials: value.isSpecials,
            userData: try value.userData.map { try leafItemUserData(from: $0) },
            versions: try value.versions.map { try fileVersion(from: $0) },
            playbackVariants: try value.playbackVariants.map { variants in
                try variants.map { try playbackVariant(from: $0) }
            },
            subtitles: value.subtitles.map { subtitleInfoBasic(from: $0) },
            intro: value.intro.map { timeRange(from: $0) },
            credits: value.credits.map { timeRange(from: $0) },
            effectiveSubtitleMode: value.effectiveSubtitleMode,
            effectiveShowForcedSubtitles: value.effectiveShowForcedSubtitles,
            effectiveSubtitleTrackSignature: value.effectiveSubtitleTrackSignature.map {
                subtitleTrackSignature(from: $0)
            },
            overlaySummary: value.overlaySummary.map { techOverlay(from: $0) },
            audiobook: try value.audiobook.map { try audiobookDetail(from: $0) },
            pendingTranslationLanguage: value.pendingTranslationLanguage,
            videos: value.videos.map { $0.map { itemVideo(from: $0) } },
            extras: try value.extras.map { try $0.map { try itemExtra(from: $0) } },
            machineTranslatedFields: value.machineTranslatedFields,
            themes: value.themes,
            played: state?.played ?? value.userData?.played ?? false,
            isFavorite: state?.isFavorite ?? false,
            inWatchlist: state?.inWatchlist ?? false,
            hasUserState: state != nil
        )
    }

    // MARK: - Detail nest OpenAPI → Kyro

    static func seasonUserData(from value: APIv2CatalogRead.WatchRollup) throws -> KyroSeasonUserData {
        KyroSeasonUserData(
            played: value.played,
            watchedCount: try catalogLegacyInt(value.watchedCount),
            unplayedCount: try catalogLegacyInt(value.unplayedCount),
            inProgressCount: try catalogLegacyInt(value.inProgressCount)
        )
    }

    static func leafItemUserData(from value: APIv2CatalogRead.WatchRollup) throws -> KyroLeafItemUserData {
        KyroLeafItemUserData(
            played: value.played,
            isInProgress: value.isInProgress,
            positionSeconds: value.positionSeconds,
            durationSeconds: value.durationSeconds,
            lastFileId: try value.lastFileId.map { try catalogLegacyID($0) },
            lastResolution: value.lastResolution
        )
    }

    static func episodeFile(from value: APIv2CatalogRead.EpisodeFile) throws -> KyroEpisodeFile {
        KyroEpisodeFile(
            fileId: try catalogLegacyID(value.fileId),
            resolution: value.resolution,
            codecVideo: value.codecVideo,
            hdr: value.hdr,
            audioChannels: try value.audioChannels.map { try catalogLegacyInt($0) },
            container: value.container,
            fileSize: value.fileSize
        )
    }

    static func subtitleInfoBasic(from value: APIv2CatalogRead.SubtitleInfo) -> KyroSubtitleInfoBasic {
        KyroSubtitleInfoBasic(
            source: value.source,
            language: value.language,
            codec: value.codec,
            forced: value.forced,
            title: value.title
        )
    }

    static func castMember(from value: APIv2CatalogRead.CastCredit) throws -> KyroCastMember {
        KyroCastMember(
            name: value.name,
            character: value.character,
            order: try catalogLegacyInt(value.order),
            personId: value.personId,
            tmdbId: value.tmdbId,
            tvdbId: value.tvdbId,
            imdbId: value.imdbId,
            photoUrl: value.photoUrl,
            photoThumbhash: value.photoThumbhash
        )
    }

    static func crewMember(from value: APIv2CatalogRead.CrewCredit) -> KyroCrewMember {
        KyroCrewMember(
            name: value.name,
            job: value.job,
            personId: value.personId,
            tmdbId: value.tmdbId,
            tvdbId: value.tvdbId,
            imdbId: value.imdbId,
            photoUrl: value.photoUrl,
            photoThumbhash: value.photoThumbhash
        )
    }

    static func person(from value: APIv2CatalogRead.Person) -> KyroPerson {
        KyroPerson(
            id: value.id,
            name: value.name,
            bio: value.bio,
            birthDate: value.birthDate,
            deathDate: value.deathDate,
            birthplace: value.birthplace,
            photoUrl: value.photoUrl,
            photoThumbhash: value.photoThumbhash,
            tmdbId: value.tmdbId,
            imdbId: value.imdbId,
            tvdbId: value.tvdbId
        )
    }

    static func subtitleTrackSignature(from value: APIv2CatalogRead.WatchSubtitleSignature) -> KyroSubtitleTrackSignature {
        KyroSubtitleTrackSignature(
            source: value.source,
            language: value.language,
            codec: value.codec,
            label: value.label,
            forced: value.forced,
            hearingImpaired: value.hearingImpaired
        )
    }

    static func itemVideo(from value: APIv2CatalogRead.ItemVideoInfo) -> KyroItemVideo {
        KyroItemVideo(
            kind: value.kind,
            site: value.site,
            siteKey: value.siteKey,
            name: value.name,
            language: value.language,
            isOfficial: value.isOfficial
        )
    }

    static func itemExtra(from value: APIv2CatalogRead.ItemExtraInfo) throws -> KyroItemExtra {
        KyroItemExtra(
            contentId: value.contentId,
            kind: value.kind,
            title: value.title,
            durationSeconds: try value.durationSeconds.map { try catalogLegacyInt($0) },
            fileId: try value.fileId.map { try catalogLegacyInt($0) },
            stillUrl: value.stillUrl,
            stillThumbhash: value.stillThumbhash
        )
    }

    static func audiobookDetail(from value: APIv2CatalogRead.AudiobookDetailExtension) throws -> KyroAudiobookDetail {
        KyroAudiobookDetail(
            authors: value.authors.map { audiobookPerson(from: $0) },
            narrators: value.narrators.map { audiobookPerson(from: $0) },
            publisher: value.publisher,
            totalDurationSeconds: try catalogLegacyInt(value.totalDurationSeconds),
            series: try value.series.map { try audiobookSeriesGroup(from: $0) },
            otherNarrations: try value.otherNarrations.map { try audiobookNarration(from: $0) },
            related: try audiobookRelatedContent(from: value.related)
        )
    }

    static func audiobookPerson(from value: APIv2CatalogRead.AudiobookPerson) -> KyroAudiobookPerson {
        KyroAudiobookPerson(
            personId: value.personId,
            name: value.name,
            photoUrl: value.photoUrl,
            photoThumbhash: value.photoThumbhash
        )
    }

    static func audiobookSeriesGroup(from value: APIv2CatalogRead.AudiobookSeriesGroup) throws -> KyroAudiobookSeriesGroup {
        KyroAudiobookSeriesGroup(
            name: value.name,
            entries: try value.entries.map { try audiobookRelatedItem(from: $0) }
        )
    }

    static func audiobookNarration(from value: APIv2CatalogRead.AudiobookNarration) throws -> KyroAudiobookNarration {
        KyroAudiobookNarration(
            contentId: value.contentId,
            title: value.title,
            year: try value.year.map { try catalogLegacyInt($0) },
            narrators: value.narrators
        )
    }

    static func audiobookRelatedContent(from value: APIv2CatalogRead.AudiobookRelatedContent) throws -> KyroAudiobookRelatedContent {
        KyroAudiobookRelatedContent(
            alsoByAuthor: try value.alsoByAuthor.map { try audiobookRelatedItem(from: $0) },
            similar: try value.similar.map { try audiobookRelatedItem(from: $0) }
        )
    }

    static func audiobookRelatedItem(from value: APIv2CatalogRead.AudiobookRelatedItem) throws -> KyroAudiobookRelatedItem {
        KyroAudiobookRelatedItem(
            contentId: value.contentId,
            title: value.title,
            year: try value.year.map { try catalogLegacyInt($0) },
            posterUrl: value.posterUrl,
            seriesIndex: try value.seriesIndex.map { try catalogLegacyInt($0) }
        )
    }

    // MARK: - File / track / marker OpenAPI → Kyro

    static func fileVersion(from value: APIv2CatalogRead.FileVersion) throws -> KyroFileVersion {
        KyroFileVersion(
            fileId: try catalogLegacyID(value.fileId),
            fileName: value.fileName,
            resolution: value.resolution,
            codecVideo: value.codecVideo,
            codecAudio: value.codecAudio,
            hdr: value.hdr,
            container: value.container,
            fileSize: value.fileSize,
            duration: Double(value.duration),
            bitrate: try catalogLegacyInt(value.bitrate),
            videoTracks: try value.videoTracks.map { try $0.map { try videoTrack(from: $0) } },
            audioTracks: try value.audioTracks.map { try $0.map { try audioTrack(from: $0) } },
            subtitleTracks: try value.subtitleTracks.map { try $0.map { try subtitleTrack(from: $0) } },
            chapters: try value.chapters.map { try $0.map { try versionChapter(from: $0) } },
            intro: value.intro.map { timeRange(from: $0) },
            credits: value.credits.map { timeRange(from: $0) },
            recap: value.recap.map { timeRange(from: $0) },
            presentationKind: value.presentationKind,
            presentationGroupKey: value.presentationGroupKey,
            presentationPartIndex: try value.presentationPartIndex.map { try catalogLegacyInt($0) },
            presentationPartTotal: try value.presentationPartTotal.map { try catalogLegacyInt($0) },
            editionRaw: value.editionRaw,
            editionKey: value.editionKey,
            effectiveAudioTrackIndex: try value.effectiveAudioTrackIndex.map { try catalogLegacyInt($0) },
            effectiveAudioLanguage: value.effectiveAudioLanguage,
            trickplayAvailable: nil
        )
    }

    static func fileVersion(from value: APIv2CatalogRead.WatchFileVersion) throws -> KyroFileVersion {
        KyroFileVersion(
            fileId: try catalogLegacyID(value.fileId),
            fileName: value.fileName,
            resolution: value.resolution,
            codecVideo: value.codecVideo,
            codecAudio: value.codecAudio,
            hdr: value.hdr,
            container: value.container,
            fileSize: value.fileSize,
            duration: Double(value.duration),
            bitrate: try catalogLegacyInt(value.bitrate),
            videoTracks: try value.videoTracks.map { try $0.map { try videoTrack(from: $0) } },
            audioTracks: try value.audioTracks.map { try $0.map { try audioTrack(from: $0) } },
            subtitleTracks: try value.subtitleTracks.map { try $0.map { try subtitleTrack(from: $0) } },
            chapters: try value.chapters.map { try $0.map { try versionChapter(from: $0) } },
            intro: value.intro.map { timeRange(from: $0) },
            credits: value.credits.map { timeRange(from: $0) },
            recap: value.recap.map { timeRange(from: $0) },
            presentationKind: value.presentationKind,
            presentationGroupKey: value.presentationGroupKey,
            presentationPartIndex: try value.presentationPartIndex.map { try catalogLegacyInt($0) },
            presentationPartTotal: try value.presentationPartTotal.map { try catalogLegacyInt($0) },
            editionRaw: value.editionRaw,
            editionKey: value.editionKey,
            effectiveAudioTrackIndex: try value.effectiveAudioTrackIndex.map { try catalogLegacyInt($0) },
            effectiveAudioLanguage: value.effectiveAudioLanguage,
            trickplayAvailable: value.trickplayAvailable
        )
    }

    static func playbackVariant(from value: APIv2CatalogRead.PlaybackVariant) throws -> KyroPlaybackVariant {
        KyroPlaybackVariant(
            variantId: value.variantId,
            editionRaw: value.editionRaw,
            editionKey: value.editionKey,
            presentationKind: value.presentationKind,
            presentationGroupKey: value.presentationGroupKey,
            partCount: try catalogLegacyInt(value.partCount),
            totalDuration: value.totalDuration.map(Double.init),
            defaultFileId: try value.defaultFileId.map { try catalogLegacyID($0) },
            parts: try value.parts.map { try playbackVariantPart(from: $0) }
        )
    }

    static func playbackVariantPart(from value: APIv2CatalogRead.PlaybackVariantPart) throws -> KyroPlaybackVariantPart {
        KyroPlaybackVariantPart(
            partIndex: try catalogLegacyInt(value.partIndex),
            defaultFileId: try value.defaultFileId.map { try catalogLegacyID($0) },
            totalDuration: value.totalDuration.map(Double.init),
            versions: try value.versions.map { try fileVersion(from: $0) }
        )
    }

    static func videoTrack(from value: APIv2CatalogRead.VideoTrack) throws -> KyroVideoTrack {
        KyroVideoTrack(
            index: nil,
            codec: value.codec,
            width: try value.width.map { try catalogLegacyInt($0) },
            height: try value.height.map { try catalogLegacyInt($0) },
            frameRate: value.frameRate,
            bitrate: try value.bitrate.map { try catalogLegacyInt($0) },
            profile: value.profile,
            level: try value.level.map { try catalogLegacyInt($0) },
            bitDepth: try value.bitDepth.map { try catalogLegacyInt($0) },
            colorRange: value.colorRange,
            colorSpace: value.colorSpace,
            colorPrimaries: value.colorPrimaries,
            colorTransfer: value.colorTransfer,
            videoRange: value.videoRange,
            dolbyVision: value.dolbyVision,
            title: value.title,
            language: nil
        )
    }

    static func audioTrack(from value: APIv2CatalogRead.AudioTrack) throws -> KyroAudioTrack {
        KyroAudioTrack(
            index: nil,
            codec: value.codec,
            channels: try value.channels.map { try catalogLegacyInt($0) },
            channelLayout: value.layout,
            bitrate: try value.bitrate.map { try catalogLegacyInt($0) },
            sampleRate: try value.sampleRate.map { try catalogLegacyInt($0) },
            language: value.language,
            title: value.title,
            embeddedTitle: value.embeddedTitle,
            isDefault: value.`default`
        )
    }

    static func subtitleTrack(from value: APIv2CatalogRead.VersionSubtitleTrack) throws -> KyroSubtitleTrack {
        KyroSubtitleTrack(
            index: try value.index.map { try catalogLegacyInt($0) },
            codec: value.codec,
            language: value.language,
            title: value.title,
            embeddedTitle: value.embeddedTitle,
            forced: value.forced,
            hearingImpaired: value.hearingImpaired,
            isDefault: value.`default`,
            external: value.external,
            externalPath: value.fileName
        )
    }

    static func versionChapter(from value: APIv2CatalogRead.VersionChapter) throws -> KyroVersionChapter {
        KyroVersionChapter(
            index: try catalogLegacyInt(value.index),
            title: value.title,
            startSeconds: value.startSeconds,
            endSeconds: value.endSeconds,
            source: value.source,
            thumbnailUrl: value.thumbnailUrl,
            thumbnailThumbhash: value.thumbnailThumbhash
        )
    }

    static func timeRange(from value: APIv2CatalogRead.Marker) -> KyroTimeRange {
        KyroTimeRange(start: value.start, end: value.end)
    }

    static func timeRange(from value: APIv2CatalogRead.WatchMarker) -> KyroTimeRange {
        KyroTimeRange(start: value.startSeconds, end: value.endSeconds)
    }

    private static func url(_ string: String?) -> URL? {
        string.flatMap(URL.init(string:))
    }
}
