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

## 4. Subsequent Batches Roadmap

- **Batch 2 (Proactive Bounded Matching & Expanded Sport Adapters):**
  - Hook `TVSportsIntelligenceEngine` into `KyroSportsLiveNowModel` so schedule, catalog, and EPG
    revision changes proactively pre-warm bounded event-to-channel associations for the live/imminent
    slate without blocking the main actor.
  - Add sport adapters and canonical team/event aliases for NCAAB, Combat (UFC/Boxing), and
    Motorsports (F1/NASCAR) where schedule feeds are supported, plus expanded international club/RSN
    alias tables.
- **Batch 3 (Local ML / Entity Resolution / Ranking Evaluation):**
  - Build a realistic 10k–40k channel synthetic + sanitized held-out benchmark comparing deterministic
    `TVSportsIntelligenceEngine` ranking against lightweight on-device token/trigram/logistic ranking
    (CoreML / NaturalLanguage / pure Swift) on Top-1/Top-3/Top-5 accuracy, memory, and cold/warm
    latency — adopting ML components only where they demonstrably beat the deterministic baseline
    with 0% false autoplay and zero off-device data transmission.
- **Batch 4 (Consolidation & Physical Acceptance):**
  - Fold Build 16 Apple TV physical acceptance feedback and sanitized real-world provider titles into
    the consolidated Build 17 release (packaging/publishing only upon explicit per-release owner
    authorization).
