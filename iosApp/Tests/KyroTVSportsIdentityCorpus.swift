#if KYRO_SPORTS_RANKING_HOST_TESTS
import Foundation

/// Labels describe the fixture's intended live contents, not the strength of its metadata.
/// The only observed provider title is tagged separately. No provider URLs or IDs are used.
enum KyroTVSportsIdentityCorpus {
    struct Profile {
        let league: KyroSportLeague
        let home: String
        let away: String
        let short: String
        let alternate: String
        let typo: String
        let neighbor: String
        let other: String
        var tournament: String? = nil

        var category: String {
            switch league {
            case .soccer: "Fútbol"
            case .collegeFootball: "NCAAF"
            default: league.rawValue.uppercased()
            }
        }
        var pair: String { "\(home) vs \(away)" }
        var isTennis: Bool { league == .atp || league == .wta }
        var slot: String { tournament.map { "\($0): \(pair)" } ?? pair }
    }

    static let profiles: [Profile] = [
        .init(league: .nfl, home: "New York Giants", away: "Dallas Cowboys", short: "NYG at DAL",
              alternate: "NY Giants at Cowboys", typo: "Gaints vs Cowbays", neighbor: "Gaints vs Cowbays",
              other: "Philadelphia Eagles"),
        .init(league: .nba, home: "Los Angeles Lakers", away: "Boston Celtics", short: "LAL vs BOS",
              alternate: "LA Lakers vs Celtics", typo: "Lakres vs Celtcis", neighbor: "Bakers vs Celtcis",
              other: "Phoenix Suns"),
        .init(league: .collegeFootball, home: "Jacksonville State", away: "Sam Houston", short: "JXST at SHSU",
              alternate: "Jax State at Sam Houston State", typo: "Jacksnoville vs Houstno", neighbor: "Jacksonvile vs Houstno",
              other: "Liberty"),
        .init(league: .mlb, home: "New York Yankees", away: "Boston Red Sox", short: "NYY at BOS",
              alternate: "NY Yankees at Red Sox", typo: "Yankes vs Red Soxx", neighbor: "Yankes vs Red Soxx",
              other: "Baltimore Orioles"),
        .init(league: .nhl, home: "Los Angeles Kings", away: "New York Rangers", short: "LAK vs NYR",
              alternate: "LA Kings vs NY Rangers", typo: "Kigns vs Rangres", neighbor: "Wings vs Rangres",
              other: "Boston Bruins"),
        .init(league: .atp, home: "Rei Sakamoto", away: "Moïse Kouamé", short: "Sakamoto v Kouame",
              alternate: "Kouame, Moise vs Rei Sakamoto", typo: "Sakmoto vs Koume", neighbor: "Sakmoto vs Koume",
              other: "Gabriel Diallo", tournament: "Next Gen ATP Finals"),
        .init(league: .wta, home: "Iga Świątek", away: "Zheng Qinwen", short: "Swiatek v Qinwen",
              alternate: "Qinwen, Zheng vs Iga Swiatek", typo: "Switek vs Qinwn", neighbor: "Switek vs Qinwn",
              other: "Coco Gauff", tournament: "WTA Finals"),
        .init(league: .soccer, home: "Atlético Madrid", away: "Real Sociedad", short: "ATM vs RSO",
              alternate: "Atletico de Madrid contra Real Sociedad", typo: "Atletco vs Socieded",
              neighbor: "Atletco vs Socieded", other: "Real Betis"),
    ]

    struct Row {
        let label: String
        let matches: Bool
        var title: String = "Arena Live HD"
        var guide: String? = nil
        var summary: String? = nil
        var guideAge: TimeInterval = 0
        var guideOffset: TimeInterval = 0
        var expectedAuto: Bool? = nil
    }

    static func rows(_ p: Profile) -> [Row] {
        let zone = p.isTennis ? "@ 11 Dec 10:10 AM ET" : "12/11 10:10 AM ET"
        let dated = "\(p.slot) \(zone)"
        let stale = dated.replacingOccurrences(of: zone,
            with: p.isTennis ? "@ 10 Dec 10:10 AM ET" : "12/10 10:10 AM ET")
        var rows: [Row] = [
            .init(label: "full-guide", matches: true, guide: p.pair, expectedAuto: true),
            .init(label: "reverse-guide", matches: true, guide: "\(p.away) vs \(p.home)", expectedAuto: true),
            .init(label: "short-guide", matches: true, guide: p.short),
            .init(label: "alternate-guide", matches: true, guide: p.alternate),
            .init(label: "summary-only", matches: true, guide: p.category, summary: p.pair, expectedAuto: false),
            .init(label: "refresh-due-guide", matches: true, guide: p.pair, guideAge: 18 * 3_600, expectedAuto: true),
            .init(label: "expired-guide", matches: true, guide: p.pair, guideAge: 48 * 3_600, expectedAuto: false),
            .init(label: "wrong-opponent", matches: false, guide: "\(p.home) vs \(p.other)", expectedAuto: false),
            .init(label: "replay-guide", matches: false, guide: "\(p.pair) (Replay)", expectedAuto: false),
            .init(label: "late-guide", matches: false, guide: p.pair, guideOffset: 7_200, expectedAuto: false),
            .init(label: "dated-slot", matches: true, title: dated, expectedAuto: true),
            .init(label: "undated-slot", matches: true, title: p.slot, expectedAuto: false),
            .init(label: "previous-day-slot", matches: false, title: stale, expectedAuto: false),
            .init(label: "different-zone", matches: false,
                  title: dated.replacingOccurrences(of: " ET", with: " PT"), expectedAuto: false),
            .init(label: "mixed-timestamps", matches: false,
                  title: "\(p.slot) @ 2026-12-11T15:10:00Z / 12/11 11:10 AM ET", expectedAuto: false),
            .init(label: "contradictory-current-guide", matches: false,
                  title: dated, guide: "\(p.home) vs \(p.other)", expectedAuto: false),
            .init(label: "expired-conflicting-guide", matches: true, title: dated,
                  guide: "\(p.home) vs \(p.other)", guideAge: 48 * 3_600, expectedAuto: true),
            .init(label: "unrelated-current-studio", matches: true,
                  title: dated, guide: "Around the League", expectedAuto: true),
            .init(label: "two-typos", matches: true, title: p.typo, expectedAuto: false),
            // Same surface signal as the typo row, but a different feed. Reports of a near-name
            // collision must count against fuzzy precision even if the scorer cannot disambiguate.
            .init(label: "near-name-negative", matches: false, title: p.neighbor, expectedAuto: false),
        ]
        if p.isTennis {
            rows += [
                .init(label: "24h-zoned-slot", matches: true, title: "\(p.slot) @ 11 Dec 15:10 UTC", expectedAuto: true),
                .init(label: "cet-24h-slot", matches: true, title: "\(p.slot) @ 11 Dec 16:10 CET", expectedAuto: true),
                .init(label: "est-fixed-slot", matches: true, title: "\(p.slot) @ 11 Dec 10:10 AM EST", expectedAuto: true),
                .init(label: "24h-unzoned-slot", matches: true, title: "\(p.slot) @ 11 Dec 15:10", expectedAuto: false),
                .init(label: "24h-conflicting-slot", matches: false,
                      title: "\(p.slot) @ 11 Dec 15:10 UTC / 11 Dec 11:10 AM ET", expectedAuto: false),
                .init(label: "bare-finals", matches: true, title: "Finals: \(p.pair) \(zone)", expectedAuto: false),
                .init(label: "opposite-tour", matches: false,
                      title: "\(p.league == .wta ? "ATP" : "WTA") Finals: \(p.pair) \(zone)", expectedAuto: false),
                .init(label: "doubles", matches: false, guide: "Doubles: \(p.pair)", expectedAuto: false),
                .init(label: "both-initials", matches: true,
                      title: "\(p.tournament!): \(p.home.first!). \(p.home.split(separator: " ").last!) vs \(p.away.first!). \(p.away.split(separator: " ").last!) \(zone)",
                      expectedAuto: false),
            ]
        }
        if p.league == .soccer {
            rows += [
                .init(label: "football-localization", matches: true, guide: "Football: \(p.pair)"),
                .init(label: "soccer-other-code", matches: false, guide: "NFL Football: \(p.pair)", expectedAuto: false),
                .init(label: "multilingual-replay", matches: false,
                      guide: "Fútbol: \(p.pair) (Repetición)", expectedAuto: false),
                .init(label: "french-replay", matches: false,
                      guide: "Football: \(p.pair) (Rediffusion)", expectedAuto: false),
                .init(label: "german-replay", matches: false,
                      guide: "Football: \(p.pair) (Wiederholung)", expectedAuto: false),
            ]
        }
        return rows
    }

    static let start = Date(timeIntervalSince1970: 1_797_001_800) // 2026-12-11 15:10 UTC
    static let now = start.addingTimeInterval(75 * 60)

    static func event(_ p: Profile) -> KyroSportsGame {
        func side(_ name: String, _ away: Bool) -> KyroGameTeam {
            let abbr = p.short.components(separatedBy: p.short.contains(" at ") ? " at " :
                (p.short.contains(" v ") ? " v " : " vs "))
            let words = name.split(separator: " ")
            let splitName = [.nfl, .nba, .nhl, .mlb].contains(p.league)
            let nicknameLength = p.league == .mlb && away ? 2 : 1
            return .init(team: .init(id: away ? "away" : "home", league: p.league,
                abbreviation: abbr[away ? 1 : 0],
                nickname: splitName ? words.suffix(nicknameLength).joined(separator: " ") : name,
                location: splitName ? words.dropLast(nicknameLength).joined(separator: " ") : nil))
        }
        return .init(id: .init(provider: "fixture", league: p.league, rawID: "identity"), league: p.league,
                     startTime: start, status: .live, home: side(p.home, false), away: side(p.away, true),
                     tournament: p.tournament, isSingles: p.isTennis)
    }

    struct Input {
        let provider: UUID
        let request: KyroSportsStreamMatchRequest
        let channel: LiveTVChannel
        let guide: EPGIndex?
    }

    static func input(_ row: Row, profile: Profile, provider: UUID) throws -> Input {
        let channel = LiveTVChannel(id: provider.uuidString + ":1", guideID: row.guide == nil ? nil : "station",
            name: row.title, streamURL: URL(string: "https://example.invalid/1")!, logoURL: nil,
            category: profile.category, streamID: 1)
        let guide = try row.guide.map { title in
            let program = EPGProgram(channelID: "station", start: start.addingTimeInterval(row.guideOffset),
                end: start.addingTimeInterval(row.guideOffset + 10_800), title: title, summary: row.summary)
            return try EPGIndex(document: .init(channels: [.init(id: "station", displayNames: [row.title])],
                programs: [program]), fetchedAt: now.addingTimeInterval(-row.guideAge), now: now, limits: EPGLimits())
        }
        return .init(provider: provider, request: .init(game: event(profile), now: now), channel: channel, guide: guide)
    }

    static func selection(_ input: Input, index: KyroSportsChannelIndex, keys: [String: [Int32]]?) -> (retrieved: Bool, auto: Bool) {
        let game = input.request.game
        let now = input.request.now
        let result = KyroSportsStreamMatcher.match(request: input.request, index: index, guide: input.guide, guideKeys: keys)
        let discovered = result.matches + result.overflowMatches
        let strict = discovered.filter { KyroSportsStreamMatcher.hasStrictTVEventIdentity($0, game: game, now: now) }
        let eligible = TVSmartStreamSelection.eligibleMatches(strict, isGuide: { $0.source == .guide },
            channelName: { $0.channel.name }, stationsOnListing: { match in
                guard let key = input.guide?.channelKey(guideID: match.channel.guideID, name: match.channel.name) else { return nil }
                return keys?[key]?.map { index.channels[Int($0)].name }
            }).eligible
        let ordered = KyroSportsBroadcastRanking.order(eligible, game: game, context: .init(game: game), input: .standard, now: now)
        let queue = TVSmartStreamSelection.sportsQueue(ordered, feed: {
            .init(id: $0.channel.id, url: $0.channel.streamURL, streamID: $0.channel.streamID, name: $0.channel.name, favorite: false)
        }, provider: input.provider, limit: 3)
        return (discovered.contains { $0.channel.id == input.channel.id }, queue.contains { $0.channel.id == input.channel.id })
    }

    /// Advisory-only spelling experiment. One substitution, insertion, deletion or adjacent swap.
    /// Exact strong anchors are allowed, but a fuzzy side must use a strong anchor
    /// of at least five characters. Two different words must support the two sides.
    static func fuzzyLead(title: String, game: KyroSportsGame) -> Bool {
        let context = KyroSportsStreamMatcher.MatchContext(game: game)
        let evidence = KyroSportsStreamMatcher.analyze(title, context: context)
        guard !evidence.nonEvent, !evidence.leagueConflict else { return false }
        let tokens = KyroSportsStreamMatcher.phraseTokens(title)
        func hits(_ side: KyroSportsStreamMatcher.Participant) -> [(offset: Int, edit: Bool)] {
            tokens.enumerated().compactMap { offset, token in
                if side.strongAnchors.contains(token) { return (offset, false) }
                return side.strongAnchors.contains(where: { $0.count >= 5 && oneEdit($0, token) }) ? (offset, true) : nil
            }
        }
        let away = hits(context.away)
        return hits(context.home).contains { lhs in away.contains { rhs in
            lhs.offset != rhs.offset && (lhs.edit || rhs.edit)
        } }
    }

    static func oneEdit(_ lhs: String, _ rhs: String) -> Bool {
        let a = Array(lhs), b = Array(rhs)
        guard abs(a.count - b.count) <= 1 else { return false }
        if a.count != b.count {
            let (short, long) = a.count < b.count ? (a, b) : (b, a)
            let first = zip(short, long).prefix(while: { $0 == $1 }).count
            return short.dropFirst(first).elementsEqual(long.dropFirst(first + 1))
        }
        let diffs = a.indices.filter { a[$0] != b[$0] }
        if diffs.count == 1 { return true }
        guard diffs.count == 2, diffs[1] == diffs[0] + 1 else { return false }
        return a[diffs[0]] == b[diffs[1]] && a[diffs[1]] == b[diffs[0]]
    }

    struct Counts {
        var rows = 0, positives = 0, retrieved = 0, auto = 0, trueAuto = 0, fuzzyTrue = 0, fuzzyFalse = 0
        var description: String {
            "n=\(rows) retrieved=\(retrieved)/\(positives) precision=\(trueAuto)/\(auto) recall=\(trueAuto)/\(positives) falseAuto=\(auto - trueAuto)/\(rows - positives) abstain=\(rows - auto)/\(rows) fuzzyExtraTP=\(fuzzyTrue) fuzzyExtraFP=\(fuzzyFalse)"
        }
    }

    static func run(provider: UUID) throws {
        let baseline = ProcessInfo.processInfo.environment["KYRO_IDENTITY_BASELINE"] == "1"
        var total = Counts()
        func record(_ row: Row, profile: Profile, count: inout Counts) throws {
            let input = try input(row, profile: profile, provider: provider)
            let index = KyroSportsChannelIndex.build(channels: [input.channel], providerID: provider)!
            let actual = selection(input, index: index, keys: input.guide.flatMap { index.guideKeyMap(for: $0) })
            let fuzzy = !actual.retrieved && [row.title, row.guide].compactMap { $0 }
                .contains { fuzzyLead(title: $0, game: input.request.game) }
            func add(_ counters: inout Counts) {
                counters.rows += 1
                counters.positives += row.matches ? 1 : 0
                counters.retrieved += actual.retrieved && row.matches ? 1 : 0
                counters.auto += actual.auto ? 1 : 0
                counters.trueAuto += actual.auto && row.matches ? 1 : 0
                counters.fuzzyTrue += fuzzy && row.matches ? 1 : 0
                counters.fuzzyFalse += fuzzy && !row.matches ? 1 : 0
            }
            add(&count)
            if row.label != "reported-no-epg" { add(&total) }
            if let expected = row.expectedAuto, expected != actual.auto {
                let detail = "\(profile.league.rawValue)/\(row.label) expected auto=\(expected), got \(actual.auto), retrieved=\(actual.retrieved)"
                print("CORPUS mismatch: \(detail)")
                if !baseline { preconditionFailure(detail) }
            }
            if actual.auto && !row.matches { print("CORPUS false autoplay: \(profile.league.rawValue)/\(row.label)") }
        }
        var observed = Counts()
        let atp = profiles.first { $0.league == .atp }!
        try record(.init(label: "reported-no-epg", matches: true,
            title: "Tennis 02: ATP Next Gen Finals: Kouame, Moise - Sakamoto, Rei @ 11 Dec 10:10 AM ET",
            expectedAuto: true), profile: atp, count: &observed)
        print("CORPUS sanitized owner evidence: \(observed.description)")
        for profile in profiles {
            var count = Counts()
            for row in rows(profile) { try record(row, profile: profile, count: &count) }
            print("CORPUS synthetic \(profile.league.rawValue): \(count.description)")
        }
        print("CORPUS synthetic total: \(total.description)")
        if !baseline {
            precondition(total.auto == total.trueAuto, "a labeled non-live feed entered the automatic queue")
        }
        try runHeldOut(provider: provider)
        try benchmark(provider: provider)
    }

    static func runHeldOut(provider: UUID) throws {
        var doubles = Counts()
        var teamHeldOut = Counts()
        func makeGame(league: KyroSportLeague, homeName: String, homeAbbr: String, homeLoc: String?,
                      awayName: String, awayAbbr: String, awayLoc: String?,
                      tournament: String? = nil, isSingles: Bool = true) -> KyroSportsGame {
            .init(id: .init(provider: "heldout", league: league, rawID: "\(league.rawValue)-\(homeAbbr)-\(awayAbbr)"),
                  league: league, startTime: start, status: .live,
                  home: .init(team: .init(id: "home", league: league, abbreviation: homeAbbr, nickname: homeName, location: homeLoc)),
                  away: .init(team: .init(id: "away", league: league, abbreviation: awayAbbr, nickname: awayName, location: awayLoc)),
                  tournament: tournament, isSingles: isSingles)
        }
        func check(_ label: String, game: KyroSportsGame, category: String, matches: Bool,
                   title: String = "Arena Live HD", guide: String? = nil, expectedAuto: Bool,
                   count: inout Counts) throws {
            let channel = LiveTVChannel(id: provider.uuidString + ":99", guideID: guide == nil ? nil : "station",
                                        name: title, streamURL: URL(string: "https://example.invalid/99")!,
                                        logoURL: nil, category: category, streamID: 99)
            let guideIndex = try guide.map { gTitle in
                let program = EPGProgram(channelID: "station", start: start,
                                         end: start.addingTimeInterval(10_800), title: gTitle, summary: nil)
                return try EPGIndex(document: .init(channels: [.init(id: "station", displayNames: [title])],
                                                    programs: [program]),
                                    fetchedAt: now, now: now, limits: EPGLimits())
            }
            let input = Input(provider: provider, request: .init(game: game, now: now), channel: channel, guide: guideIndex)
            let index = KyroSportsChannelIndex.build(channels: [channel], providerID: provider)!
            let actual = selection(input, index: index, keys: guideIndex.flatMap { index.guideKeyMap(for: $0) })
            count.rows += 1
            count.positives += matches ? 1 : 0
            count.retrieved += actual.retrieved && matches ? 1 : 0
            count.auto += actual.auto ? 1 : 0
            count.trueAuto += actual.auto && matches ? 1 : 0
            precondition(actual.auto == expectedAuto, "HELDOUT mismatch: \(label) expected auto=\(expectedAuto), got \(actual.auto), retrieved=\(actual.retrieved)")
        }

        // 1. Held-out ATP Doubles (positives + adversarial negatives)
        let atpDoubles = makeGame(league: .atp,
                                  homeName: "Marcelo Arévalo / Mate Pavić", homeAbbr: "ARP", homeLoc: nil,
                                  awayName: "Harri Heliövaara / Henry Patten", awayAbbr: "HHP", awayLoc: nil,
                                  tournament: "ATP Finals", isSingles: false)
        try check("atp-doubles/full-guide", game: atpDoubles, category: "ATP", matches: true,
                  guide: "Doubles: Arévalo / Pavić vs Heliövaara / Patten", expectedAuto: true, count: &doubles)
        try check("atp-doubles/reversed-partners", game: atpDoubles, category: "ATP", matches: true,
                  guide: "Patten & Heliovaara vs Pavic / Arevalo", expectedAuto: true, count: &doubles)
        try check("atp-doubles/dated-slot", game: atpDoubles, category: "ATP", matches: true,
                  title: "Tennis 04: ATP Finals: Arevalo / Pavic vs Heliovaara / Patten @ 11 Dec 10:10 AM ET",
                  expectedAuto: true, count: &doubles)
        try check("atp-doubles/cet-24h-slot", game: atpDoubles, category: "ATP", matches: true,
                  title: "Tennis 04: ATP Finals: Patten & Heliovaara - Pavic & Arevalo @ 11 Dec 16:10 CET",
                  expectedAuto: true, count: &doubles)
        try check("atp-doubles/wrong-partner", game: atpDoubles, category: "ATP", matches: false,
                  title: "Tennis 04: ATP Finals: Arevalo / Koolhof vs Heliovaara / Patten @ 11 Dec 10:10 AM ET",
                  expectedAuto: false, count: &doubles)
        try check("atp-doubles/singles-label", game: atpDoubles, category: "ATP", matches: false,
                  guide: "Singles: Arevalo / Pavic vs Heliovaara / Patten", expectedAuto: false, count: &doubles)
        try check("atp-doubles/singles-two-players", game: atpDoubles, category: "ATP", matches: false,
                  title: "Tennis 04: ATP Finals: Mate Pavic vs Henry Patten @ 11 Dec 10:10 AM ET",
                  expectedAuto: false, count: &doubles)
        try check("atp-doubles/opposite-tour", game: atpDoubles, category: "WTA", matches: false,
                  title: "Tennis 04: WTA Finals: Arevalo / Pavic vs Heliovaara / Patten @ 11 Dec 10:10 AM ET",
                  expectedAuto: false, count: &doubles)
        try check("atp-doubles/replay", game: atpDoubles, category: "ATP", matches: false,
                  guide: "Doubles: Arevalo / Pavic vs Heliovaara / Patten (Rediffusion)",
                  expectedAuto: false, count: &doubles)
        try check("atp-doubles/conflicting-guide", game: atpDoubles, category: "ATP", matches: false,
                  title: "Tennis 04: ATP Finals: Arevalo / Pavic vs Heliovaara / Patten @ 11 Dec 10:10 AM ET",
                  guide: "Doubles: Arevalo / Pavic vs Bolelli / Vavassori", expectedAuto: false, count: &doubles)

        // Shared surname across opposing doubles pairs requires full given names.
        let sharedSurnameDoubles = makeGame(league: .atp,
                                            homeName: "Rajeev Ram / Joe Salisbury", homeAbbr: "RMS", homeLoc: nil,
                                            awayName: "Andy Ram / Matthew Ebden", awayAbbr: "RME", awayLoc: nil,
                                            tournament: "ATP Finals", isSingles: false)
        try check("atp-doubles/shared-surname-ambiguous", game: sharedSurnameDoubles, category: "ATP", matches: false,
                  guide: "Doubles: Ram / Salisbury vs Ram / Ebden", expectedAuto: false, count: &doubles)
        try check("atp-doubles/shared-surname-full", game: sharedSurnameDoubles, category: "ATP", matches: true,
                  guide: "Doubles: Rajeev Ram / Joe Salisbury vs Andy Ram / Matthew Ebden", expectedAuto: true, count: &doubles)

        // 2. Held-out WTA Doubles (positives + adversarial negatives)
        let wtaDoubles = makeGame(league: .wta,
                                  homeName: "Kateřina Siniaková / Taylor Townsend", homeAbbr: "SNT", homeLoc: nil,
                                  awayName: "Gabriela Dabrowski / Erin Routliffe", awayAbbr: "DBR", awayLoc: nil,
                                  tournament: "WTA Finals", isSingles: false)
        try check("wta-doubles/full-guide", game: wtaDoubles, category: "WTA", matches: true,
                  guide: "WTA Doubles: Siniaková / Townsend vs Dabrowski / Routliffe", expectedAuto: true, count: &doubles)
        try check("wta-doubles/reversed-partners", game: wtaDoubles, category: "WTA", matches: true,
                  guide: "Townsend & Siniakova vs Routliffe / Dabrowski", expectedAuto: true, count: &doubles)
        try check("wta-doubles/utc-24h-slot", game: wtaDoubles, category: "WTA", matches: true,
                  title: "Tennis 05: WTA Finals: Siniakova / Townsend vs Dabrowski / Routliffe @ 11 Dec 15:10 UTC",
                  expectedAuto: true, count: &doubles)
        try check("wta-doubles/wrong-partner", game: wtaDoubles, category: "WTA", matches: false,
                  guide: "WTA Doubles: Siniakova / Krejcikova vs Dabrowski / Routliffe", expectedAuto: false, count: &doubles)
        try check("wta-doubles/undated-slot", game: wtaDoubles, category: "WTA", matches: true,
                  title: "Tennis 05: WTA Finals: Siniakova / Townsend vs Dabrowski / Routliffe",
                  expectedAuto: false, count: &doubles)
        try check("wta-doubles/german-replay", game: wtaDoubles, category: "WTA", matches: false,
                  guide: "WTA Doubles: Siniakova / Townsend vs Dabrowski / Routliffe (Wiederholung)",
                  expectedAuto: false, count: &doubles)

        // 3. Held-out unseen team sports & soccer (abbreviations, city-only collision guard, American football veto)
        let bearsLions = makeGame(league: .nfl, homeName: "Bears", homeAbbr: "CHI", homeLoc: "Chicago",
                                  awayName: "Lions", awayAbbr: "DET", awayLoc: "Detroit")
        try check("heldout-nfl/abbr-guide", game: bearsLions, category: "NFL", matches: true,
                  guide: "CHI at DET", expectedAuto: true, count: &teamHeldOut)
        try check("heldout-nfl/city-only-collision-guard", game: bearsLions, category: "NFL", matches: true,
                  guide: "Chicago at Detroit", expectedAuto: false, count: &teamHeldOut)
        try check("heldout-nfl/abbr-wrong-sport", game: bearsLions, category: "NBA", matches: false,
                  guide: "NBA: CHI at DET", expectedAuto: false, count: &teamHeldOut)

        let billsChiefs = makeGame(league: .nfl, homeName: "Bills", homeAbbr: "BUF", homeLoc: "Buffalo",
                                   awayName: "Chiefs", awayAbbr: "KC", awayLoc: "Kansas City")
        try check("heldout-nfl/two-letter-abbr-abstain", game: billsChiefs, category: "NFL", matches: true,
                  guide: "BUF at KC", expectedAuto: false, count: &teamHeldOut)

        let bayernBvb = makeGame(league: .soccer, homeName: "Bayern München", homeAbbr: "FCB", homeLoc: nil,
                                 awayName: "Borussia Dortmund", awayAbbr: "BVB", awayLoc: nil)
        try check("heldout-soccer/football-eu", game: bayernBvb, category: "Soccer", matches: true,
                  guide: "Football: Bayern Munchen vs Borussia Dortmund", expectedAuto: true, count: &teamHeldOut)
        try check("heldout-soccer/college-football-veto", game: bayernBvb, category: "Soccer", matches: false,
                  guide: "College Football: Bayern Munchen vs Borussia Dortmund", expectedAuto: false, count: &teamHeldOut)
        try check("heldout-soccer/american-football-veto", game: bayernBvb, category: "Soccer", matches: false,
                  guide: "American Football: Bayern Munchen vs Borussia Dortmund", expectedAuto: false, count: &teamHeldOut)
        try check("heldout-soccer/diferido-replay", game: bayernBvb, category: "Fútbol", matches: false,
                  guide: "Fútbol: Bayern Munchen contra Borussia Dortmund (Diferido)", expectedAuto: false, count: &teamHeldOut)

        // 4. Held-out advisory manual-only likely matches + lightweight local ranking evaluation
        let fuzzyCatalog: [LiveTVChannel] = [
            LiveTVChannel(id: provider.uuidString + ":201", guideID: nil, name: "Pears vs Loins",
                          streamURL: URL(string: "https://example.invalid/201")!, logoURL: nil, category: "Sports", streamID: 201),
            LiveTVChannel(id: provider.uuidString + ":202", guideID: nil, name: "NFL: Bears vs Loins 12/11 10:10 AM ET",
                          streamURL: URL(string: "https://example.invalid/202")!, logoURL: nil, category: "NFL", streamID: 202),
            LiveTVChannel(id: provider.uuidString + ":203", guideID: nil, name: "NFL: Bears vs Loins (Replay)",
                          streamURL: URL(string: "https://example.invalid/203")!, logoURL: nil, category: "NFL", streamID: 203),
        ]
        let fuzzyIndex = KyroSportsChannelIndex.build(channels: fuzzyCatalog, providerID: provider)!
        let likelyLeads = KyroSportsStreamMatcher.advisoryFuzzyLeads(for: bearsLions, index: fuzzyIndex,
                                                                     excluding: [], stale: false, limit: 5)
        precondition(likelyLeads.count == 2, "replay must be excluded from advisory likely leads")
        precondition(likelyLeads.allSatisfy { !$0.isAutoPlayEligible && $0.confidence == .low },
                     "advisory likely leads must never be auto-play eligible")
        precondition(likelyLeads.first?.channel.id == provider.uuidString + ":202",
                     "lightweight local ranking must rank 1-exact-side + league + dated typo lead above 0-exact-side near-name collision")

        print("HELDOUT doubles: \(doubles.description)")
        print("HELDOUT team+soccer: \(teamHeldOut.description)")
        print("PASS heldout advisory likely leads: replay excluded, 0 autoPlay, top-1 ranked exact+league+dated typo over near-name collision")
    }

    static func benchmark(provider: UUID) throws {
        let distractors = (2...5_001).map { (id: Int) in
            LiveTVChannel(id: provider.uuidString + ":\(id)", guideID: nil, name: "Regional Sports Backup \(id)",
                          streamURL: URL(string: "https://example.invalid/\(id)")!, logoURL: nil, category: "Sports", streamID: id)
        }
        func milliseconds(_ body: () -> Void) -> Double {
            let start = DispatchTime.now().uptimeNanoseconds
            body()
            return Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000
        }
        for profile in profiles {
            let row = rows(profile).first { $0.label == (profile.isTennis ? "dated-slot" : "full-guide") }!
            let input = try input(row, profile: profile, provider: provider)
            let catalog = [input.channel] + distractors
            let index = KyroSportsChannelIndex.build(channels: catalog, providerID: provider)!
            let keys = input.guide.flatMap { index.guideKeyMap(for: $0) }
            let warm = (0..<11).map { _ in milliseconds { _ = selection(input, index: index, keys: keys) } }.sorted()
            let cold = (0..<3).map { _ in milliseconds {
                let coldIndex = KyroSportsChannelIndex.build(channels: catalog, providerID: provider)!
                _ = selection(input, index: coldIndex, keys: input.guide.flatMap { coldIndex.guideKeyMap(for: $0) })
            } }.sorted()
            print(String(format: "CORPUS timing %@ / %d ch: warm p50/p95 %.2f/%.2f ms; cold median/max %.2f/%.2f ms",
                         profile.league.rawValue, catalog.count, warm[5], warm[10], cold[1], cold[2]))
        }
        let nflProfile = profiles[0]
        let fuzzyRow = rows(nflProfile).first { $0.label == "two-typos" }!
        let fuzzyInput = try input(fuzzyRow, profile: nflProfile, provider: provider)
        let fuzzyCatalog = [fuzzyInput.channel] + distractors
        let fuzzyIndex = KyroSportsChannelIndex.build(channels: fuzzyCatalog, providerID: provider)!
        let fuzzyWarm = (0..<11).map { _ in milliseconds {
            let leads = KyroSportsStreamMatcher.advisoryFuzzyLeads(
                for: fuzzyInput.request.game, index: fuzzyIndex, excluding: [], stale: false, limit: 5)
            precondition(leads.count == 1 && !leads[0].isAutoPlayEligible)
        } }.sorted()
        print(String(format: "CORPUS timing advisory-fuzzy-fallback / %d ch: warm p50/p95 %.2f/%.2f ms",
                     fuzzyCatalog.count, fuzzyWarm[5], fuzzyWarm[10]))
    }
}
#endif
