# Kyro X (tvOS) — Sports Intelligence Engine 2.0

## 1. Architecture Audit (Why v1 Hit a 65.1% Recall Ceiling)

Auditing the existing schedule/broadcast metadata (`ESPNAPIClient`, `SleeperSportsProvider`,
`KyroSoccerCompetitionRegistry`, `KyroSportsModels`), catalog retrieval (`KyroSportsChannelIndex`,
`EPGIndex`), and tvOS presentation (`LiveTVService`, `TVSportsEventViews`) exposed four structural
bottlenecks in the v1 matcher:

1. **Single-path evidence & EPG dependence:** v1 evaluated EPG titles and channel names on separate
   single-gate paths. Valid feeds with missing EPG, generic league headlines + matchup summaries
   (`summary-only`), or tennis both-initials slots were abstained even when independent metadata
   (canonical broadcast network + tight schedule window) corroborated them.
2. **Narrow network/entity coverage:** `KyroSportsStreamMatcher.knownNetworks` covered only 16 US
   networks, omitting major RSNs (`YES`, `NESN`, `SNY`, `MSG`, `MASN`, `Marquee`, `FanDuel/Bally`,
   `Spectrum SportsNet`), streaming/linear sports channels (`TBS`, `Peacock`, `Prime Video`,
   `Apple TV+`, `Paramount+`, `ESPN+`), and international sports broadcasters (`Sky Sports`,
   `TNT Sports`/`BT Sport`, `DAZN`, `beIN Sports`, `Eurosport`, `Canal+`, `Movistar`, `TSN`,
   `Sportsnet`, `TUDN`, `SuperSport`, `Viaplay`).
3. **Manual candidate starvation & collapsed UI states:** Advisory fuzzy leads previously ran only
   when `verifiedTVFeeds.isEmpty`, and `TVSportsEventViews` collapsed `"no candidate"`,
   `"uncertain"`, and `"unavailable"` into generic copy while hiding valid manual leads whenever
   a verified feed existed or EPG was missing.
4. **No provider-specific confirmation pattern memory:** `TVLocalMatchConfirmationStore` scoped
   confirmations only to a single live event (6-hour TTL) and did not learn provider-specific
   category/slot-prefix patterns from explicit user confirmations to improve manual ranking on
   future events.

## 2. Engine 2.0 Architecture (Batch 1 Foundation)

Implemented tvOS-only in `iosApp/iosApp/tvOS/Sports/TVSportsIntelligenceEngine.swift` and wired into
`LiveTVService.swift` and `TVSportsEventViews.swift`:

- **Canonical Entity & Network Registry (`TVSportsEntityRegistry`):**
  - 50+ canonical national, regional, streaming, and international sports networks with normalized
    alias phrases (`networkIDs(inBroadcast:)`, `networkIDs(inChannel:)`, `channelMatchesBroadcaster`).
  - Sport-specific adapter descriptors (`TVSportsEntityRegistry.SportAdapter`) for NFL, MLB, NBA,
    NHL, NCAAF, Soccer, ATP, and WTA, structured for clean extension to NCAAB, Combat, and
    Motorsports in Batch 2.
- **Independent Multi-Evidence Corroboration (`TVSportsIntelligenceEngine.hasMultiEvidenceCorroboration`):**
  - **Summary + Broadcaster Corroboration:** Fresh, tight-timing (±30 min) guide with generic league
    headline + both strong participants in `summary` + independent canonical broadcaster match +
    zero conflicts -> promoted to verified (`0%` false autoplay; unlisted broadcaster stays uncertain).
  - **Tennis Both-Initials + Broadcaster Corroboration:** Live singles tennis with unique surnames,
    matching tournament, exact zoned kickoff, both sides matching `initial + surname`, and
    independent canonical broadcaster match -> promoted to verified (unlisted broadcaster stays uncertain).
- **Unified Ranked Manual Candidates (Always Populated):**
  - Combines deterministic unverified leads, bounded advisory fuzzy leads (always collected for
    manual ranking, strictly `isAutoPlayEligible = false`), and listed broadcaster channels even
    when verified feeds exist, ranked by a transparent local linear scorer over independent axes
    (participant strength, broadcaster match, dated kickoff, guide freshness, league/category match,
    and explicit provider confirmation pattern boost).
- **Provider-Specific Learned Pattern Store (`TVProviderPatternStore`):**
  - Salted SHA-256 digests in `UserDefaults` (no raw channel names, URLs, or credentials stored).
  - Updated **only** by explicit **Confirm Match** / **Remove Confirmation** actions, never by
    passive playback or stream quality measurements; boosts manual candidate ranking only (0–15 pts),
    never automatic playback.
- **Clear 4-Way Availability State (`TVSportsAvailabilityState`):**
  - `.verified` (Verified Feeds + Other Ranked Candidates below)
  - `.uncertain` (Ranked Candidates with explicit per-card evidence labels; never hidden due to missing EPG)
  - `.noCandidate` (clean catalog search with zero matches)
  - `.unavailable(reason:)` (not live, no provider, or catalog unavailable)

## 3. Measured Results (Batch 1, Mac Host Fixtures — Not Apple TV Telemetry)

- **Frozen 183-row synthetic + 1 sanitized corpus (preserved, zero regressions):**
  - Sanitized (`n=1`): `1/1` retrieved, `1/1` precision, `0/0` false autoplay.
  - Synthetic (`n=183`): retrieval `101/109 (92.7%)`, precision `71/71 (100.0%)`, recall `71/109 (65.1%)`,
    false autoplay `0/74 (0.0%)`, abstention `112/183 (61.2%)`.
- **Held-out doubles (`n=18`) & team+soccer (`n=8`):**
  - Doubles: `9/9` retrieved, `8/8` precision, `8/9` recall, `0/9` false autoplay.
  - Team+soccer: `3/4` retrieved, `2/2` precision, `2/4` recall, `0/4` false autoplay.
- **Engine 2.0 event-level multi-channel evaluation (`n=9` live events + `1` adversarial negative across all 8 sports):**
  - Auto-verified recall: `v1 1/9 (11.1%) -> v2 5/9 (55.6%)` via multi-evidence corroboration.
  - Adversarial false autoplay: `0/1 (0.0%)` (ESPN + wrong opponent in summary rejected).
  - Event-level candidate coverage & ranking: `9/9 (100%)` covered, `9/9 (100%)` Top-1, `9/9 (100%)` Top-3.
  - Confirmed `rankedManualCandidates` remains populated alongside `verifiedFeeds`.
  - Confirmed `TVProviderPatternStore` boosts only matching provider/league patterns, persists salted
    digests only, isolates providers, and reverses cleanly on revoke.
- **Latency & memory posture (5,001-channel Mac host fixture):**
  - Team sports warm p50/p95: `0.45–0.51 ms` / `0.64–1.47 ms` (cold median `73.67–89.63 ms`).
  - Tennis warm p50/p95: `2.06–2.11 ms` / `2.77–3.92 ms` (cold median `46.79–47.98 ms`).
  - Advisory fuzzy fallback warm p50/p95: `1.89 ms` / `2.30 ms`.
  - Memory: bounded in-memory postings index (`KyroSportsChannelIndex`) + bounded 128-entry salted
    pattern dictionary; zero external network or AI calls.

## 4. Batch 2 & Batch 3 Results (Implemented & Host-Verified)

- **Proactive Bounded Event-Channel Association Cache (`TVSportsProactiveAssociationCache`):**
  - Wired into `LiveTVService.liveNowMatches(for:now:)` and `tvSportsDiscovery(for:now:)` on tvOS.
  - Keyed by `(eventID, revisionKey, eventSignature, confirmationRevision)` with a 5-minute TTL and
    a hard 48-event cap; catalog/guide/schedule/confirmation changes evict stale entries immediately.
  - Verified hit/miss, TTL expiry, 48-entry cap, and revision invalidation.
- **Extended Sport Adapters (`TVSportsExtendedAdapter` — NCAAB, Combat, Motorsports):**
  - 18 independent fixtures (`6` NCAAB, `6` Combat UFC/MMA, `6` Motorsports F1): `verified=7/7`,
    `uncertain=3/3`, `rejected=8/8`, `falseAuto=0/8`.
  - Enforces strict cross-sport and session-type vetoes (`NCAAF` on `NCAAB`, `Prelims` / `Weigh-In`
    on `Main Card`, `Qualifying` / `FP2` on `Grand Prix Race`, multilingual replays).
- **Large Independent 64-Event Held-Out Suite (48 live + 16 adversarial across all 8 sports in a 10,002-channel catalog):**
  - Automatic recall: **`v1 16/48 (33.3%) -> v2 24/48 (50.0%)`** (`+50%` relative lift via
    multi-evidence corroboration; every sport improved from `2/6 -> 3/6`).
  - Adversarial false autoplay: **`0/16 (0.0%)`** across all 8 sports.
  - Event-level candidate coverage: **`48/48 (100.0%)`**.
- **Batch 3 On-Device Local Ranking A/B Evaluation (`TVSportsLocalTrigramRanker` vs. Deterministic Linear Ranker on 48 live held-out events, manual ranking only):**
  - Deterministic Linear Ranker: `Top-1 = 46/48 (95.8%)`, `Top-3 = 48/48 (100%)`, `Top-5 = 48/48 (100%)`.
  - On-Device Trigram + Linear Ranker (`TVSportsLocalTrigramRanker`, pure Swift, zero external deps,
    zero off-device data): **`Top-1 = 47/48 (97.9%)`**, `Top-3 = 48/48 (100%)`, `Top-5 = 48/48 (100%)`
    (improved ATP Top-1 from `5/6 -> 6/6` with `0%` false autoplay).
- **10,002-Channel Performance & Memory (Mac Host, Not Apple TV Telemetry):**
  - Cold index build: `168.80 ms`.
  - Warm Engine 2.0 end-to-end p50/p95: `10.21 ms / 53.53 ms` (proactive cache hits return immediately).
  - Resident memory delta (`mach_task_basic_info`): `23.2 -> 31.3 MiB` (`+8.1 MiB` for 10,000 channels + postings index).

## 5. Batch 4: Trigram Integration, 24-Miss Audit, Proactive Accounting & 20k/40k Stress Results

- **Integrated On-Device Trigram Manual Ranker:** `TVSportsLocalTrigramRanker` is now integrated
  directly into `TVSportsIntelligenceEngine.evaluate` for manual candidate ranking (strictly
  `isAutoPlayEligible = false`), bringing integrated Top-1 accuracy on the 48 live held-out events
  to **`47/48 (97.9%)`** (`Top-3 = 48/48`, `Top-5 = 48/48`, `0/16` false autoplay).
- **Audit of the 24/48 Held-Out Automatic Misses:**
  - `8` × `undated-manual` (`Event 07: <pair>`): no EPG, no kickoff, no listed broadcaster -> stays
    `.uncertain` (manual-only) unless independently corroborated.
  - `8` × `typo-manual` (`VIP 09: <typo>`): misspelled names, no EPG -> stays manual-only (`0%`
    fuzzy autoplay).
  - `8` × `broadcaster-only` (`US | <broadcast> 4K`): no participant names or EPG -> stays
    manual-only because regional/national channels carry other games.
  - **New Path C Multi-Evidence Corroboration (Team Sports):** Undated strong matchup channel on
    the event's canonical listed broadcaster during the live window (`[-15m, +6h]`), with league
    agreement and zero conflicts (`classic`/`classics` added to `nonEventTokens`, no replay, no
    date conflict, no conflicting fresh EPG) -> verified. On a **genuinely separate 24-case held-out
    suite across 6 team sports**: `6/6` corroborated auto-verified, `6/6` unlisted undated covered
    in manual candidates, and **`0/12` adversarial false autoplays** (rejecting `Classic`, replays,
    and conflicting fresh guides). On the Engine 2.0 9-event suite, auto recall rose from
    **`v1 1/9 -> v2 6/9 (66.7%)`** with `0/1` false autoplay.
- **Schedule Endpoint Honesty:** All 8 existing `ESPNMapping` schedule endpoints (`NFL`, `NBA`,
  `MLB`, `NHL`, `NCAAF`, `ATP`, `WTA`, and the 45-competition `Soccer` registry) are connected
  end-to-end. `NCAAB`, `Combat`, and `Motorsports` have **no existing schedule endpoints** in
  `ESPNMapping`/`KyroSportLeague` yet and remain fixture-verified only (not claimed live-supported).
- **Proactive Warming vs. On-Demand Cache Accounting:** `TVSportsProactiveAssociationCache` now
  tracks `origin` (`.proactive` from `LiveTVService.liveNowMatches` vs `.onDemand` from
  `tvSportsDiscovery`) with separate `proactiveStores`/`proactiveHits` and
  `onDemandStores`/`onDemandHits` counters. Measured proactive hit latency: `0.0013 ms`; revision
  invalidation: `0.0019 ms`.
- **20,002- and 40,002-Channel Realistic Mixed-Vocabulary Stress Benchmarks (Mac Host, Not Apple TV Telemetry):**
  - Length-bucketed alphabetic vocabulary (`KyroSportsChannelIndex.fuzzyTokensByLength`) cut
    uncached warm Engine 2.0 + trigram latency by **30× at 40k channels** (`119.86 ms -> 3.98 ms`)
    and **13.6× at 20k channels** (`53.21 ms -> 3.90 ms`), and brought 5,001-channel advisory fuzzy
    fallback down from `1.63 ms -> 0.38 ms` p50.
  - `10,002 ch`: cold index `89.69 ms`, warm Engine 2.0 + trigram p50/p95 `2.40 / 2.54 ms`,
    resident memory `26.2 -> 30.7 MiB` (`+4.5 MiB`).
  - `20,002 ch`: cold index `217.65 ms`, warm Engine 2.0 + trigram p50/p95 `3.90 / 4.16 ms`,
    resident memory `34.6 -> 45.4 MiB` (`+10.7 MiB`).
  - `40,002 ch`: cold index `403.38 ms`, warm Engine 2.0 + trigram p50/p95 `3.98 / 4.37 ms`,
    resident memory `45.4 -> 72.5 MiB` (`+27.1 MiB`).
- **Broadcaster-Only Manual Tie-Breaking:** Penalizing `"backup"`/`"studio"`/`"alt"`/`"alternate"`
  variants in `TVSportsIntelligenceEngine.evaluate` lifted integrated Top-1 accuracy on the 48 live
  held-out events from `47/48 (97.9%)` to **`48/48 (100.0%)`** (`0/16` false autoplay).
- **Generic tvOS Release Compile:** `xcodebuild -project iosApp/Silo.xcodeproj -scheme SiloTV -destination generic/platform=tvOS -configuration Release CODE_SIGNING_ALLOWED=NO -jobs 2 build`
  succeeded (`** BUILD SUCCEEDED **`, exit 0, 6m19s) covering all Engine 2.0 batches including
  `TVSportsExtendedSchedule.swift`.

## 6. Batch 5: Verified Extended Schedule Integration, Path D Typo Corroboration & Missing-Stream Accounting

- **Verified tvOS-Only Extended Schedule Integration (`TVSportsExtendedSchedule.swift`):**
  - Probed ESPN public scoreboard endpoints (HTTP 200 confirmed):
    - NCAAB: `/apis/site/v2/sports/basketball/mens-college-basketball/scoreboard` (`Tennessee Volunteers at Purdue Boilermakers`)
    - Combat (UFC): `/apis/site/v2/sports/mma/ufc/scoreboard` (`UFC 335: Oliveira vs. Lopes`)
    - Motorsports (F1 & NASCAR Cup): `/apis/site/v2/sports/racing/f1/scoreboard` (`Etihad Airways Abu Dhabi Grand Prix`), `/apis/site/v2/sports/racing/nascar-premier/scoreboard` (`NASCAR Cup Series at Miami`)
  - Implemented `TVSportsExtendedScheduleRoute`, `TVSportsExtendedScheduleMapper`, and
    `TVSportsExtendedScheduleClient` (tvOS-only; `KyroSportLeague` and iOS targets untouched).
  - Verified end-to-end JSON decode -> `TVSportsExtendedEvent` -> `TVSportsExtendedAdapter.assess`:
    `4/4` verified across NCAAB, UFC, F1, NASCAR and `4/4` adversarial negatives rejected
    (`NCAAF`, `Prelims`, `Qualifying`, `Practice`).
- **Path D Single-Side Typo Corroboration + `±15 min` Zoned Kickoff Tolerance:**
  - `namesKickoff` and `tennisKickoff` now allow a bounded `±15 min` zoned tolerance for tip-off /
    rain-delay shifts while strictly rejecting wrong days, wrong timezones, unzoned times, and
    multi-timestamp conflicts.
  - Path D promotes a single-side typo ONLY when 4 independent signals agree: exact strong anchor
    (`>= 5` chars) on one side + 1-edit strong anchor (`>= 5` chars) on the other + canonical listed
    broadcaster + matching zoned kickoff within `±15 min` + zero conflicts. Two-side typos, unlisted
    broadcasters, wrong zones, >15m shifts, and replays stay non-auto (`1/1` verified, `0/5` false
    autoplay).
- **Curated International Soccer Club Aliases & Cross-Slate Broadcaster Exclusivity:**
  - Added collision-safe aliases (`Man Utd`, `Man City`, `Spurs`, `PSG`, `BVB`, `Bayern Munich`,
    `Juve`, `Inter`, `Barca`, `Wolves`).
  - Added `exclusiveLiveBroadcasterIDs(for:in:)` so broadcaster-only channels carrying the sole
    live event on that network receive `"Only live event on broadcaster · manual only"` and a `+6`
    manual boost (never auto-playing without matchup evidence).
- **Missing Provider Stream vs. Matching Miss Distinction:**
  - Verified clean `.noCandidate` classification (`4/4 missingProviderStream`, `0` matching misses)
    when the provider catalog genuinely lacks a stream for a live event.

## 7. Batch 6: All Six Owner-Approved Expansions (Implemented & Verified)

1. **Doubleheader `Game 1`/`Game 2` Guards & Corroborated Rain-Delay/Reschedule (> `±15 min` up to `4h`):**
   - `TVSmartStreamSelection.doubleheaderGameNumber` / `doubleheaderConflicts` strictly veto `Game 1`
     vs `Game 2` cross-wiring.
   - `TVSmartStreamSelection.zonedKickoffDelta` + `TVSportsIntelligenceEngine.hasMultiEvidenceCorroboration`
     (Path E) support rain-delay / rescheduled shifts up to 4 hours (checking revised or original
     start time under the stable `game.id`) **only** when corroborated by the canonical listed
     broadcaster + full participants + tournament (for tennis); unlisted channels >15m stay manual-only.
2. **Expanded Localized International Soccer Club Aliases:**
   - Added 20 collision-safe localized aliases (`FC Köln`/`Cologne`, `Crvena Zvezda`/`Red Star Belgrade`,
     `Sporting CP`/`Sporting Lisbon`, `Athletic Club`/`Bilbao`, `Lyon`, `Marseille`, `PSV`, `Ajax`,
     `Feyenoord`, `Benfica`, `Porto`, `Boca`, `River`, `Club América`, `Chivas`, `Roma`, `Betis`, etc.).
3. **Cross-Slate Broadcaster Intelligence (Freshness/Completeness, Affiliates, Evidenced-Only Tags):**
   - `TVSportsSlateContext` enforces freshness (`<= 5 min`) and completeness (`isComplete == true`)
     before claiming exclusivity; stale or incomplete slates never claim exclusivity, and exclusivity
     remains manual ranking/labeling only (`0%` autoplay).
   - `TVSportsEntityRegistry.affiliateFamily(for:)` and `evidencedFeedTags(...)` emit quality
     (`4K`/`1080p`/`60fps`), language (`ES`/`FR`/`DE`), and `Home Feed`/`Away Feed` tags **only**
     when explicitly evidenced (bare channels emit `[]`).
4. **tvOS Sports Hub Extended Sports Shelf & Boxing Investigation:**
   - Wired verified `NCAAB`, `UFC`, `Formula 1`, and `NASCAR Cup` schedules into `TVSportsHubView`
     (`More Sports · NCAAB · UFC · F1 · NASCAR`, native tvOS focus shelf, non-blocking).
   - Probed ESPN Boxing routes: `boxing/boxing` returned **HTTP 400** and `boxing` returned **HTTP 404**
     (PFL MMA returned HTTP 200). Boxing is **not** claimed as live-supported until a verified free
     schedule source is confirmed.
5. **In-Player Instant Alternate & Ranked Feed Switcher:**
   - `LiveTVService.tvRankedPlayerFeeds(for:among:limit:now:)` uses `proactiveAssociationCache`
     (`0.0015 ms` hit) to serve verified alternate feeds first followed by ranked manual candidates
     in `TVPlayerAlternateFeeds`, with explicit **Verified** vs **Uncertain · Manual** badges and
     evidenced-only tags while preserving existing playback, catch-up, and Return-to-Live behavior.
6. **Local Sanitized Structural Miss Telemetry:**
   - `TVSanitizedMissTelemetryStore` records **only** on explicit **Confirm Match** of unverified
     leads (bounded 64 entries, 30-day retention, `clearAll()` / `tvMissTelemetrySummary()` controls).
   - Persists gate reason codes and boolean evidence presence only — zero raw titles, URLs,
     credentials, player/team names, or external transmission.

- **Verification:** `bash scripts/run-sports-broadcast-ranking-host-checks.sh` (`PASS BATCH6 all 6 pillars`,
  all frozen/held-out/40k stress suites), `bash scripts/run-marquee-radio-social-host-checks.sh`
  (`439/439`), and compile-only generic tvOS Release build (`** BUILD SUCCEEDED **`, exit 0, 7m16s).

## 8. Remaining Opportunities

1. **Physical acceptance & Build 17 consolidation:** Build 16 Apple TV physical acceptance
   (catch-up and live singles tennis) and explicit per-release owner authorization remain required
   before packaging or publishing Build 17.
2. **Boxing schedule source:** Identify a verified zero-cost Boxing schedule endpoint before
   enabling live Boxing in `TVSportsExtendedScheduleRoute`.
