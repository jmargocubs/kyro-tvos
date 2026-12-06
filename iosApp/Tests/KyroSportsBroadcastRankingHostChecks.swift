#if KYRO_SPORTS_RANKING_HOST_TESTS
import Foundation

// Sports Hub broadcast ranking: event accuracy, quality, reliability and preferences against
// lineups shaped like common IPTV providers (synthetic names, no real provider data). Identical
// on the iOS and tvOS branches; the final digest must match between them.

@main @MainActor
enum KyroSportsBroadcastRankingHostChecks {
    nonisolated(unsafe) static var count = 0
    nonisolated(unsafe) static var digest: [String] = []
    static let now = Date(timeIntervalSince1970: 1_800_000_000)

    static func check(_ valid: Bool, _ message: String) {
        if !valid { FileHandle.standardError.write(Data("FAILED: \(message)\n".utf8)) }
        precondition(valid, message)
        count += 1
    }

    static func main() {
        qualityParsing()
        broadcastKinds()
        dedicatedBeatsLocalAffiliates()
        dedicatedFHDBeatsGenericAndNationalNetworks()
        simultaneousGamesAndWrongTeams()
        abbreviationsReplaysAndMissingGuide()
        homeAwayRegionalAndInternational()
        qualityPreferences()
        reliabilityAndMislabeledQuality()
        duplicatesAndRememberedPicks()
        rowLabels()
        coordinatorRecordsPassiveHistory()
        print("Sports broadcast ranking: \(count) checks passed.")
        print("Ranking digest: \(digest.joined(separator: ";").hashValueStable)")
    }

    // MARK: Fixtures

    static func team(_ nickname: String, _ location: String?, _ abbreviation: String, _ league: KyroSportLeague) -> KyroSportsTeam {
        KyroSportsTeam(id: abbreviation, league: league, abbreviation: abbreviation, nickname: nickname, location: location)
    }

    static func game(_ away: KyroSportsTeam, at home: KyroSportsTeam, broadcast: String? = nil, id: String = "g1") -> KyroSportsGame {
        KyroSportsGame(id: KyroGameID(provider: "espn", league: home.league, rawID: id), league: home.league,
                       startTime: now, status: .live, home: KyroGameTeam(team: home), away: KyroGameTeam(team: away),
                       broadcast: broadcast)
    }

    static func channel(_ id: String, _ name: String, guide: String? = nil, group: String = "Sports",
                        url: String? = nil) -> LiveTVChannel {
        LiveTVChannel(id: id, guideID: guide, name: name,
                      streamURL: URL(string: url ?? "https://iptv.example.invalid/live/\(id).ts")!,
                      logoURL: nil, category: group)
    }

    static func guide(_ listings: [(channel: String, title: String)], fetchedAt: Date? = nil) -> EPGIndex {
        let ids = Array(Set(listings.map(\.channel))).sorted()
        let document = EPGDocument(channels: ids.map { EPGChannel(id: $0, displayNames: [$0]) }, programs: listings.map {
            EPGProgram(channelID: $0.channel, start: now.addingTimeInterval(-10 * 60), end: now.addingTimeInterval(3 * 60 * 60),
                       title: $0.title)
        })
        return try! EPGIndex(document: document, fetchedAt: fetchedAt ?? now, now: now, limits: EPGLimits())
    }

    static func rank(_ game: KyroSportsGame, _ channels: [LiveTVChannel], _ guide: EPGIndex?,
                     _ input: KyroSportsRankingInput = .standard) -> KyroSportsStreamMatchResult {
        KyroSportsStreamMatcher.matchSynchronously(request: .init(game: game, now: now, ranking: input),
                                                   channels: channels, guide: guide)
    }

    static func ids(_ result: KyroSportsStreamMatchResult) -> [String] {
        (result.matches + result.overflowMatches).map(\.channel.id)
    }

    /// The pre-change order: matcher score, then guide confirmation, then channel ID.
    static func before(_ result: KyroSportsStreamMatchResult) -> [String] {
        (result.matches + result.overflowMatches).sorted(by: KyroSportsStreamMatcher.rankedBefore).map(\.channel.id)
    }

    static func report(_ title: String, _ result: KyroSportsStreamMatchResult) {
        defer { fflush(stdout) }
        let rows = result.matches + result.overflowMatches
        func name(_ id: String) -> String { rows.first { $0.channel.id == id }?.channel.name ?? id }
        print("\n\(title)")
        print("  Before: " + before(result).map(name).joined(separator: "  >  "))
        print("  After:  " + ids(result).map(name).joined(separator: "  >  "))
        digest.append(title + ":" + ids(result).joined(separator: ","))
    }

    static func health(_ edit: (inout KyroSportsStreamHealth) -> Void) -> KyroSportsStreamHealth {
        var value = KyroSportsStreamHealth()
        edit(&value)
        return value
    }

    // Teams
    static let broncos = team("Broncos", "Denver", "DEN", .nfl)
    static let chiefs = team("Chiefs", "Kansas City", "KC", .nfl)
    static let celtics = team("Celtics", "Boston", "BOS", .nba)
    static let lakers = team("Lakers", "Los Angeles", "LAL", .nba)
    static let knicks = team("Knicks", "New York", "NY", .nba)
    static let heat = team("Heat", "Miami", "MIA", .nba)
    static let royals = team("Royals", "Kansas City", "KC", .mlb)
    static let yankees = team("Yankees", "New York", "NYY", .mlb)
    static let bruins = team("Bruins", "Boston", "BOS", .nhl)
    static let rangers = team("Rangers", "New York", "NYR", .nhl)
    static let arsenal = team("Arsenal", nil, "ARS", .soccer)
    static let chelsea = team("Chelsea", nil, "CHE", .soccer)

    // MARK: Parsing and classification

    static func qualityParsing() {
        func q(_ name: String) -> KyroSportsAdvertisedQuality { .parse(name) }
        check(q("US| NFL 03 4K").resolution == .uhd && q("NBC4K").resolution == .uhd && q("FOX UHD").resolution == .uhd
              && q("Event 2160p").resolution == .uhd, "4K, UHD, 2160p and glued NBC4K read as 4K")
        check(q("ESPN FHD").resolution == .fhd && q("ESPN 1080p").resolution == .fhd && !q("ESPN 1080p").interlaced,
              "FHD and 1080p read as 1080p")
        check(q("CBS 1080i").resolution == .fhd && q("CBS 1080i").interlaced, "1080i is 1080 lines, interlaced")
        check(q("ABC HD").resolution == .hd && q("ABC 720p").resolution == .hd && q("ESPNHD").resolution == .hd, "HD and 720p")
        check(q("Sky Sports HDR").resolution == .unknown && q("Sky Sports HDR").dynamicRange == .hdr,
              "HDR alone does not establish 4K")
        check(q("NBC 4K HDR10").dynamicRange == .hdr10 && q("BBC UHD HLG").dynamicRange == .hlg
              && q("Event 4K Dolby Vision").dynamicRange == .dolbyVision && q("Event 4K DV").dynamicRange == .dolbyVision,
              "HDR10, HLG and Dolby Vision are told apart")
        check(q("NFL 01 1080p 60fps").frameRate == 60 && q("EPL 50p").frameRate == 50 && q("ESPN 1080p").frameRate == nil,
              "frame-rate tags, not resolutions")
        check(q("Sports Plus").resolution == .unknown, "no label, no claim")
    }

    static func broadcastKinds() {
        func kind(_ name: String, group: String = "Sports", source: KyroSportsStreamMatch.Source = .guide) -> KyroSportsBroadcastKind {
            KyroSportsBroadcastRanking.kind(of: KyroSportsStreamMatch(
                id: name, channel: channel(name, name, group: group), program: nil, confidence: .medium, score: 0,
                reasons: [], isStale: false, source: source))
        }
        check(kind("NFL 03: Broncos @ Chiefs", source: .channelName) == .dedicated, "an event channel is dedicated")
        check(kind("ESPN+ 07") == .dedicated && kind("USA | NFL 03") == .dedicated && kind("NBA League Pass 5 FHD") == .dedicated
              && kind("Live Match 4", group: "PPV Events") == .dedicated, "event slots are dedicated")
        check(kind("FOX 5 Atlanta") == .local && kind("US| CBS 4 Denver (KCNC)") == .local && kind("WNBC") == .local
              && kind("ABC 7 Boston WCVB HD") == .local, "stations are local affiliates")
        check(kind("USA | FOX UHD") == .national && kind("NBC4K") == .national && kind("CBS") == .national
              && kind("ESPN 4K") == .national && kind("ES | NBC") == .national && kind("CBS Sports Network HD") == .national && kind("UK| Sky Sports Main Event FHD") == .national,
              "network feeds are national")
        check(kind("NBC Sports Chicago HD") == .regional && kind("NESN") == .regional && kind("YES Network HD") == .regional
              && kind("FanDuel Sports Kansas City") == .regional, "regional sports networks")
        check(kind("Sports Plus 4K") == .alternate, "anything else is an alternate broadcast")
    }

    // MARK: Ranking scenarios

    /// The reported problem: local CBS stations outranked a dedicated game feed.
    static func dedicatedBeatsLocalAffiliates() {
        let game = game(broncos, at: chiefs, broadcast: "CBS")
        let title = "NFL Football: Denver Broncos at Kansas City Chiefs"
        let channels = [
            channel("cbs-den", "US| CBS 4 Denver (KCNC)", guide: "kcnc"),
            channel("cbs-mil", "US| CBS 58 Milwaukee HD", guide: "wdjt"),
            channel("cbs-4k", "US| CBS 4K", guide: "cbs4k"),
            channel("nfl-03", "NFL 03: Broncos @ Chiefs 4K UHD", group: "USA | NFL Game Pass"),
            channel("nfl-07", "NFL 07: Denver Broncos vs Kansas City Chiefs FHD", group: "USA | NFL Game Pass"),
            channel("espn", "ESPN HD", guide: "espn"),
        ]
        let epg = guide([("kcnc", title), ("wdjt", title), ("cbs4k", title), ("espn", "SportsCenter")])
        let result = rank(game, channels, epg)
        report("NFL Broncos at Chiefs (CBS)", result)
        check(before(result).first == "cbs-4k" || before(result).first == "cbs-den", "before: a CBS channel led")
        check(ids(result) == ["nfl-03", "nfl-07", "cbs-4k", "cbs-mil", "cbs-den"],
              "dedicated 4K, dedicated FHD, national 4K, then local affiliates")
        check(result.autoPlayCandidates.first?.channel.id == "nfl-03", "automatic playback tries the recommended feed first")
        check(!ids(result).contains("espn"), "a generic sports channel without evidence is never matched")
        check(result.matches.first?.broadcast?.isRecommended == true
              && result.matches.dropFirst().allSatisfy { $0.broadcast?.isRecommended == false }, "one recommendation")
    }

    static func dedicatedFHDBeatsGenericAndNationalNetworks() {
        let game = game(celtics, at: lakers, broadcast: "ESPN")
        let channels = [
            channel("lp-05", "NBA League Pass 05 FHD", guide: "lp05"),
            channel("espn-4k", "ESPN 4K", guide: "espn4k"),
            channel("generic-4k", "Sports Plus 4K", guide: "sp4k"),
            channel("tnt-4k", "TNT 4K", guide: "tnt"),
        ]
        let epg = guide([("lp05", "Boston Celtics at Los Angeles Lakers"), ("espn4k", "NBA Basketball: Celtics at Lakers"),
                         ("sp4k", "NBA Today"), ("tnt", "Inside the NBA")])
        let result = rank(game, channels, epg)
        report("NBA Celtics at Lakers (ESPN)", result)
        check(ids(result) == ["lp-05", "espn-4k"], "dedicated FHD before national 4K; unrelated 4K channels never appear")
    }

    static func simultaneousGamesAndWrongTeams() {
        let celticsLakers = game(celtics, at: lakers)
        let channels = [
            channel("nba-01", "NBA 01: Celtics @ Lakers HD"),
            channel("nba-02", "NBA 02: Knicks @ Heat 4K"),
            channel("nba-03", "NBA 03: Boston Celtics vs Miami Heat 4K"),
        ]
        let result = rank(celticsLakers, channels, nil)
        report("NBA simultaneous games", result)
        check(ids(result) == ["nba-01"], "another game at the same time, even in 4K, is never offered")
        let other = rank(game(knicks, at: heat, id: "g2"), channels, nil)
        check(ids(other) == ["nba-02"], "each game gets its own channel")

        // Same nickname, other sport: NFL Giants vs MLB Giants.
        let nyg = team("Giants", "New York", "NYG", .nfl)
        let dal = team("Cowboys", "Dallas", "DAL", .nfl)
        let wrong = rank(game(dal, at: nyg, id: "g3"), [
            channel("mlb-04", "MLB 04: SF Giants @ Dallas Cowboys Stadium Tour 4K"),
            channel("mlb-05", "MLB 05: Giants vs Dodgers 4K"),
            channel("nfl-09", "NFL 09: Cowboys @ Giants FHD"),
        ], nil)
        check(ids(wrong) == ["nfl-09"], "a different league's Giants is rejected")
    }

    static func abbreviationsReplaysAndMissingGuide() {
        let game = game(broncos, at: chiefs)
        let channels = [
            channel("abbr-1", "NFL 01: DEN @ Chiefs"),
            channel("abbr-2", "NFL 02: DEN @ KC 4K"),
            channel("replay", "NFL 04: Broncos @ Chiefs (Replay) 4K"),
            channel("hl", "NFL 05: Broncos vs Chiefs Highlights 4K"),
            channel("pre", "NFL 06: Broncos @ Chiefs Pregame 4K"),
        ]
        let result = rank(game, channels, nil)
        report("NFL abbreviations, replays and no guide", result)
        check(ids(result) == ["abbr-1"], "one full name plus an abbreviation matches; two bare abbreviations, replays, highlights and pregame do not")
        check(result.matches.first?.isAutoPlayEligible == true, "\"DEN @ Chiefs\" under NFL is a confirmed match")
        // Replay listed in the guide on a dedicated slot.
        let epg = guide([("slot", "Broncos at Chiefs (Replay)")])
        check(ids(rank(game, [channel("slot", "ESPN+ 09 4K", guide: "slot")], epg)).isEmpty, "replay guide listings are rejected")
    }

    static func homeAwayRegionalAndInternational() {
        let mlb = game(royals, at: yankees, broadcast: "YES")
        let title = "MLB Baseball: Kansas City Royals at New York Yankees"
        let channels = [
            channel("yes", "YES Network HD", guide: "yes"),
            channel("fdsn-kc", "FanDuel Sports Kansas City HD", guide: "fdkc"),
            channel("mlb-05", "MLB 05: Royals @ Yankees (Home Feed) FHD"),
            channel("mlb-06", "MLB 06: Royals @ Yankees (Away Feed) FHD"),
        ]
        let result = rank(mlb, channels, guide([("yes", title), ("fdkc", title)]))
        report("MLB Royals at Yankees (home and away feeds)", result)
        let feeds = Dictionary(uniqueKeysWithValues: (result.matches + result.overflowMatches).compactMap { match in
            match.broadcast?.feed.map { (match.channel.id, $0) }
        })
        check(feeds["yes"] == nil && feeds["fdsn-kc"] == .away && feeds["mlb-05"] == .home && feeds["mlb-06"] == .away,
              "home and away feeds are identified where a name says so (YES names no team, so no guess)")
        check(Set(ids(result).prefix(2)) == ["mlb-05", "mlb-06"] && Set(ids(result).suffix(2)) == ["yes", "fdsn-kc"],
              "both dedicated feeds stay, ahead of the regional networks")

        let nhl = game(rangers, at: bruins, broadcast: "ABC")
        let nhlTitle = "NHL Hockey: New York Rangers at Boston Bruins"
        let regional = rank(nhl, [
            channel("wcvb", "US| ABC 5 Boston (WCVB) HD", guide: "wcvb"),
            channel("nesn", "NESN HD", guide: "nesn"),
            channel("abc-uhd", "USA | ABC UHD", guide: "abcuhd"),
        ], guide([("wcvb", nhlTitle), ("nesn", nhlTitle), ("abcuhd", nhlTitle)]))
        report("NHL Rangers at Bruins (ABC)", regional)
        check(ids(regional) == ["abc-uhd", "nesn", "wcvb"], "national 4K, regional sports network, then local affiliate")

        let soccer = game(chelsea, at: arsenal, broadcast: "USA Net/Peacock")
        let epl = "Premier League: Arsenal v Chelsea"
        let intl = rank(soccer, [
            channel("tele", "US| Telemundo 47 (WNJU)", guide: "wnju"),
            channel("sky", "UK| Sky Sports Main Event FHD", guide: "skyme"),
            channel("peacock", "US| Peacock Event 12", guide: "pk12"),
            channel("usa", "USA Network HD", guide: "usa"),
            channel("dazn", "DAZN 2 4K", guide: "dazn2"),
        ], guide([("wnju", "Futbol: Arsenal vs Chelsea"), ("skyme", epl), ("pk12", epl), ("usa", epl), ("dazn2", "Serie A: Inter v Milan")]))
        report("EPL Chelsea at Arsenal (international lineup)", intl)
        check(ids(intl) == ["peacock", "sky", "usa", "tele"],
              "dedicated event slot, then national networks by quality, then the local station; another match on DAZN is excluded")
    }

    static func qualityPreferences() {
        let game = game(broncos, at: chiefs)
        let channels = [
            channel("uhd", "NFL 01: Broncos @ Chiefs 4K"),
            channel("fhd", "NFL 02: Broncos @ Chiefs FHD"),
            channel("hd", "NFL 03: Broncos @ Chiefs 720p"),
            channel("plain", "NFL 04: Broncos @ Chiefs"),
        ]
        func order(_ preference: KyroSportsBroadcastPreference, health: KyroSportsStreamHealthSnapshot = .empty) -> [String] {
            ids(rank(game, channels, nil, .init(preference: preference, health: health)))
        }
        check(order(.bestAvailable) == ["uhd", "fhd", "hd", "plain"], "Best Available: 4K first")
        check(order(.prefer1080p) == ["fhd", "uhd", "hd", "plain"], "1080p Preferred: FHD first")
        check(order(.lowestBandwidth) == ["hd", "plain", "fhd", "uhd"], "Lowest Bandwidth: 720p first")
        var snapshot = KyroSportsStreamHealthSnapshot()
        snapshot.channels["hd"] = health { $0.recordSuccess(at: now.addingTimeInterval(-3_600), startup: 1.2, video: nil) }
        check(order(.mostReliable, health: snapshot).first == "hd", "Most Reliable: the stream that just played well")
        for preference in KyroSportsBroadcastPreference.allCases {
            let local = channel("local", "US| CBS 4 Denver (KCNC) 4K", guide: "kcnc")
            let mixed = rank(game, [local, channel("poss", "NFL 09: DEN @ KC 720p")] + channels.prefix(1), guide([("kcnc", "Broncos at Chiefs")]),
                             .init(preference: preference))
            check(mixed.matches.first?.isAutoPlayEligible == true, "\(preference.title) never puts weaker evidence first")
        }
        let defaults = UserDefaults(suiteName: "kyro.ranking.\(UUID())")!
        check(KyroSportsBroadcastPreference.load(from: defaults) == .bestAvailable, "Best Available is the default")
        KyroSportsBroadcastPreference.prefer1080p.save(to: defaults)
        check(KyroSportsBroadcastPreference.load(from: defaults) == .prefer1080p, "the preference persists")
        KyroSportsBroadcastPreference.bestAvailable.save(to: defaults)
        check(defaults.object(forKey: KyroSportsBroadcastPreference.defaultsKey) == nil, "the default is stored as absent")

        // Accuracy before quality: a confirmed 1080p match beats a possible 4K one.
        let accuracy = rank(game, [channel("conf", "NFL 10: Broncos @ Chiefs FHD"), channel("maybe", "Broncos Chiefs 4K", guide: "x")],
                            guide([("x", "Football: Broncos at Chiefs")], fetchedAt: now.addingTimeInterval(-3 * 24 * 3600)))
        check(accuracy.matches.first?.channel.id == "conf", "a confirmed 1080p broadcast outranks an uncertain 4K one")
    }

    static func reliabilityAndMislabeledQuality() {
        let game = game(broncos, at: chiefs)
        let channels = [channel("uhd", "NFL 01: Broncos @ Chiefs 4K"), channel("fhd", "NFL 02: Broncos @ Chiefs FHD"),
                        channel("uhd2", "NFL 03: Broncos @ Chiefs UHD")]
        var snapshot = KyroSportsStreamHealthSnapshot()
        snapshot.channels["uhd"] = health {
            $0.recordFailure(at: now.addingTimeInterval(-40 * 60), unavailableAtSource: false)
            $0.recordFailure(at: now.addingTimeInterval(-10 * 60), unavailableAtSource: false)
        }
        snapshot.channels["uhd2"] = health { $0.recordFailure(at: now.addingTimeInterval(-20 * 60), unavailableAtSource: true) }
        let failing = rank(game, channels, nil, .init(health: snapshot))
        report("NFL with a repeatedly failing 4K feed", failing)
        check(ids(failing) == ["fhd", "uhd", "uhd2"], "a reliable FHD feed outranks failing and off-air 4K feeds")
        check(failing.matches.first { $0.channel.id == "uhd" }?.broadcast?.isFailing == true, "failing streams are marked")

        let later = KyroSportsStreamMatcher.matchSynchronously(
            request: .init(game: game, now: now.addingTimeInterval(7 * 3600), ranking: .init(health: snapshot)),
            channels: channels, guide: nil)
        check(ids(later).first == "uhd", "an outage stops counting after a few hours")

        var recovered = snapshot
        recovered.channels["uhd"]?.recordSuccess(at: now.addingTimeInterval(-60), startup: 2, video: nil)
        check(ids(rank(game, channels, nil, .init(health: recovered))).first == "uhd", "one success clears the failures")

        // A "4K" channel the player measured at 1080 lines is a 1080p channel.
        var measured = KyroSportsStreamHealthSnapshot()
        measured.channels["uhd"] = health { $0.recordSuccess(at: now.addingTimeInterval(-86_400), startup: 3,
                                                                 video: .init(height: 1080, frameRate: 59.94, dynamicRange: nil)) }
        let relabeled = rank(game, channels, nil, .init(health: measured))
        check(ids(relabeled) == ["uhd2", "uhd", "fhd"], "a mislabeled 4K stream ranks as 1080p, measured before listed")
        let label = relabeled.matches.first { $0.channel.id == "uhd" }?.broadcast?.qualityLabel
        check(label == "1080p 60 fps · measured", "measured quality is labeled as measured: \(label ?? "nil")")
        check(relabeled.matches.first?.broadcast?.qualityLabel == "4K · listed", "listed quality says so")
    }

    static func duplicatesAndRememberedPicks() {
        let game = game(broncos, at: chiefs, broadcast: "CBS")
        let shared = "https://iptv.example.invalid/live/same.ts"
        let channels = [
            channel("a", "NFL 01: Broncos @ Chiefs FHD", url: shared),
            channel("b", "NFL 01: Broncos @ Chiefs FHD", group: "NFL Backup", url: shared),
            channel("c", "NFL 02: Broncos @ Chiefs FHD Alt"),
            channel("kcnc", "US| CBS 4 Denver (KCNC)", guide: "kcnc"),
        ]
        let epg = guide([("kcnc", "Broncos at Chiefs")])
        let result = rank(game, channels, epg)
        check(ids(result) == ["a", "c", "kcnc"], "the same stream listed twice appears once; an alternate feed stays")

        var picks = KyroSportsStreamHealthSnapshot()
        picks.picks[game.id.description] = "kcnc"
        picks.channels["kcnc"] = health { $0.recordSuccess(at: now.addingTimeInterval(-600), startup: nil, video: nil) }
        let remembered = rank(game, channels, epg, .init(health: picks))
        check(ids(remembered).first == "kcnc" && remembered.matches.first?.broadcast?.isRememberedPick == true,
              "the stream the viewer picked and watched for this event comes first")
        let otherGame = rank(KyroSportsGame(id: KyroGameID(provider: "espn", league: .nfl, rawID: "other"), league: .nfl,
                                            startTime: now, status: .live, home: KyroGameTeam(team: chiefs),
                                            away: KyroGameTeam(team: broncos)), channels, epg, .init(health: picks))
        check(ids(otherGame).first == "a", "a pick applies to its own event only")
    }

    static func rowLabels() {
        let game = game(broncos, at: chiefs)
        let result = rank(game, [channel("uhd", "NFL 01: Broncos @ Chiefs 4K HDR10 (Home Feed)")], nil)
        let row = KyroSportsStreamRowModel(match: result.matches[0], status: .untested, isCurrent: false)
        check(row.recommendation == "Recommended", "a confirmed best match is recommended")
        check(row.broadcastDetail == "Game feed · 4K HDR10 · listed · Home feed", "detail: \(row.broadcastDetail ?? "nil")")

        let possible = rank(game, [channel("p", "NFL 05: DEN @ Chiefs 4K", group: "Movies")], nil)
        if let match = possible.matches.first {
            let row = KyroSportsStreamRowModel(match: match, status: .untested, isCurrent: false)
            check(match.isAutoPlayEligible || row.recommendation == "Best possible match",
                  "an uncertain match is never called recommended")
        }
        let stale = rank(game, [channel("s", "Broncos Chiefs", guide: "s")],
                         guide([("s", "Football: Broncos at Chiefs")], fetchedAt: now.addingTimeInterval(-3 * 24 * 3600)))
        if let match = stale.matches.first {
            let row = KyroSportsStreamRowModel(match: match, status: .untested, isCurrent: false)
            check(row.recommendation == "Best possible match" && row.status == .possibleMatch,
                  "an uncertain match is labeled possible, not recommended")
        }
    }

    // MARK: Telemetry

    static func coordinatorRecordsPassiveHistory() {
        let defaults = UserDefaults(suiteName: "kyro.health.\(UUID())")!
        var clock = now
        let store = KyroSportsStreamHealthStore(defaults: defaults, now: { clock })
        let scheduler = RankingScheduler()
        let driver = RankingDriver()
        let coordinator = KyroSportsPlaybackCoordinator(scheduler: scheduler)
        coordinator.driver = driver
        coordinator.health = store
        let game = game(broncos, at: chiefs)
        let result = rank(game, [channel("a", "NFL 01: Broncos @ Chiefs 4K"), channel("b", "NFL 02: Broncos @ Chiefs FHD")], nil)
        driver.failing = ["a"]
        let token = coordinator.beginSearching(game)
        coordinator.start(result, for: game, token: token, allowsAutomaticPlayback: true)
        scheduler.advance(2)
        driver.state = .playing
        coordinator.sessionDidChange()
        check(driver.starts == ["a", "b"] && driver.maximumSessions == 1, "automatic playback still tries one stream at a time")
        let snapshot = store.snapshot()
        #if KYRO_SPORTS_SOURCE_404
        // Branches with Build 162's not-found handling also record the provider's 404.
        check(snapshot.channels["a"]?.failures.count == 1 && snapshot.channels["a"]?.unavailable.count == 1,
              "the refused stream is recorded as off the air")
        #else
        check(snapshot.channels["a"]?.failures.count == 1, "the refused stream is recorded as a failure")
        #endif
        check(snapshot.channels["b"]?.successes.count == 1 && snapshot.channels["b"]?.medianStartupMilliseconds == 2_000
              && snapshot.channels["b"]?.measured(at: now)?.height == 1080, "the stream that played, its startup time and measured height")
        check(snapshot.picks.isEmpty, "automatic playback is not a viewer's pick")
        let reloaded = KyroSportsStreamHealthStore(defaults: defaults, now: { clock }).snapshot()
        check(reloaded == snapshot, "history survives a relaunch")

        // A stream the viewer switches to in Other Streams and watches is remembered for the event.
        guard let other = coordinator.context?.match(for: "a") else { return check(false, "context keeps alternatives") }
        driver.failing = []
        driver.state = .connecting
        _ = coordinator.switchTo(other)
        driver.state = .playing
        coordinator.sessionDidChange()
        coordinator.sessionDidChange()
        check(store.snapshot().picks[game.id.description] == "a", "a picked stream that plays is remembered")
        check(store.snapshot().channels["a"]?.successes.count == 1, "one success per playback, not per state change")
        clock = now.addingTimeInterval(KyroSportsStreamHealthStore.pickMemory + 1)
        check(store.snapshot().picks.isEmpty, "picks are forgotten after a day")
        check(driver.starts.count == 2, "recording history starts no stream")
    }
}

private extension String {
    /// FNV-1a, stable across processes, for comparing branch outputs.
    var hashValueStable: String {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in utf8 { hash = (hash ^ UInt64(byte)) &* 0x100000001b3 }
        return String(hash, radix: 16)
    }
}

@MainActor
private final class RankingScheduler: LiveTVScheduling {
    private(set) var now: Double = 0
    private var timers: [(id: Int, due: Double, action: @MainActor @Sendable () -> Void)] = []
    private var nextID = 0

    func schedule(after seconds: Double, _ action: @escaping @MainActor @Sendable () -> Void) -> LiveTVTimerHandle {
        nextID += 1
        let id = nextID
        timers.append((id, now + seconds, action))
        return LiveTVTimerHandle { [weak self] in self?.timers.removeAll { $0.id == id } }
    }

    func advance(_ seconds: Double) {
        now += seconds
        while let index = timers.indices.filter({ timers[$0].due <= now }).min(by: { timers[$0].due < timers[$1].due }) {
            timers.remove(at: index).action()
        }
    }
}

@MainActor
private final class RankingDriver: KyroSportsPlaybackDriving {
    var state: LiveTVPlaybackState = .stopped
    var channelID: String?
    var failing: Set<String> = []
    private(set) var starts: [String] = []
    private(set) var maximumSessions = 0
    var sportsPlaybackState: LiveTVPlaybackState { state }
    var sportsPlaybackChannelID: String? { channelID }
    var sportsPlaybackFailureIsTerminal: Bool { false }
    var sportsPlaybackFailureIsUnavailableAtSource: Bool { state == .failed }
    var sportsPlaybackVideoFacts: KyroSportsVideoFacts? {
        state == .playing ? .init(height: 1080, frameRate: 59.94, dynamicRange: nil) : nil
    }
    func sportsResolve(_ channel: LiveTVChannel) -> LiveTVChannel? { channel }
    func sportsStartPlayback(_ channel: LiveTVChannel) {
        starts.append(channel.id)
        channelID = channel.id
        maximumSessions = max(maximumSessions, 1)
        state = failing.contains(channel.id) ? .failed : .connecting
    }
    func sportsPresentPlayer(_ channel: LiveTVChannel) {}
    func sportsRetunePresentedPlayer(_ channel: LiveTVChannel) -> Bool {
        channelID = channel.id
        return true
    }
    func sportsStopPlayback() { state = .stopped }
}
#endif
