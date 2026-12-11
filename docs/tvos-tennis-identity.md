# Sports identity: ATP Next Gen finals regression

The reported Sakamoto–Kouamé feed was already retrieved as a candidate.
Discovery accepted the two surnames and approximate date, but the strict tvOS
queue only accepted an ISO or US numeric kickoff. The reported `11 Dec 10:10 AM ET`
title therefore remained a manual lead, even when the Apple TV measured good
video and a quick startup. The manual picker can start an addressed channel
without the automatic identity gate; those measurements do not confirm what
played. With no provider EPG row, the Live TV player has no schedule to show.

The new route for a dedicated live singles slot requires independently named
sides, tournament identity, and a dated kickoff matching the scoreboard in the
advertised zone. Accent folding, surname-first order and reversed sides are
supported. A unique surname plus matching initial can support one side when
the other is fully named. Shared surnames require both full identities. Missing
or conflicting evidence stays manual. An unrelated fresh, channel-specific
guide entry blocks an otherwise plausible slot. No schedule is fabricated
for feeds without EPG. No quality or playback metric affects this gate.

## Host evidence

The sanitized fixture uses the reported title, a scoreboard kickoff of
15:10 UTC (10:10 ET), and no provider guide. It exercises indexed candidate
retrieval, the same strict eligibility used by the Sports hero and direct tap,
ranking, and the capped playback queue. The existing non-tennis fixtures still
exercise the shared guide gate, replay, affiliate and feed ranking paths.

On the labeled no-EPG suite: 3/3 eligible feeds, 0/11 false automatic selections
(3/3 precision, 3/3 recall on this small fixture set, not a real-world estimate).
Additional fixtures reject an out-of-window match, ambiguous same-surname
initials, doubles on the singles path, and conflicting current EPG. The warm
5,014-channel Mac fixture measured about 14 ms at p50 and 15 ms at p95 over
21 retrieval-and-identity samples. This does not measure Apple TV latency.

## Cross-sport corpus and measured improvements (post-Build 16 batch)

A labeled host corpus (`iosApp/Tests/KyroTVSportsIdentityCorpus.swift`) separates the
single sanitized owner-observed title from synthetic cases across all eight sports
(NFL, NBA, NCAAF, MLB, NHL, ATP, WTA, Soccer), covering missing EPG, team abbreviations,
aliases, doubles, multilingual names and replays, time zones (12h, 24h, fixed-offset and
DST-aware), stale/expired guides, and conflicting evidence.

### Frozen corpus comparison (183 synthetic + 1 sanitized observed; Mac host fixtures)

| Metric | Build 16 Baseline (177 synth) | Batch 1 (`c9f1b183`, 183 synth) | Batch 2 (current, 183 synth) |
| --- | --- | --- | --- |
| Sanitized owner evidence (n=1) | 1/1 ret, 1/1 prec, 0/0 false | 1/1 ret, 1/1 prec, 0/0 false | 1/1 ret, 1/1 prec, 0/0 false |
| Retrieval recall (synthetic) | 96/105 (91.4%) | 100/109 (91.7%) | 101/109 (92.7%) |
| Identity precision (synthetic) | 56/70 (80.0%) | 66/66 (100.0%) | 71/71 (100.0%) |
| Identity recall (synthetic) | 56/105 (53.3%) | 66/109 (60.6%) | 71/109 (65.1%) |
| False autoplay (synthetic) | 14/72 (19.4%) | 0/74 (0.0%) | 0/74 (0.0%) |
| Abstention (synthetic) | 107/177 (60.5%) | 117/183 (63.9%) | 112/183 (61.2%) |
| Advisory fuzzy retrieval delta | +8 TP / +8 FP | +8 TP / +8 FP | +8 TP / +8 FP (manual-only) |

### Classification of the 43 missed positives in `c9f1b183`

- **9 retrieval misses:**
  - `8` × `two-typos` (one per sport): deterministic whole-word index misses misspelled names; now surfaced exclusively as clearly labeled `"Likely match · manual only"` leads when no verified feed exists (`isAutoPlayEligible = false`, `1.88 ms` warm p50 / `2.21 ms` p95 on 5,001 channels).
  - `1` × `soccer/football-localization`: `"football"` appeared in both `ownLeagueTokens` and `otherSportTokens` for `.soccer`, causing a false `leagueConflict` veto. **Fixed** while keeping explicit American-football/other-league phrases (`nfl`, `college football`, `american football`, `ncaa`, `futsal`) unconditionally vetoed.
- **4 actionable gate misses (now fixed):**
  - `4` × `short-guide` (`nfl`, `nba`, `mlb`, `nhl`: `NYG at DAL`, `LAL vs BOS`, `NYY at BOS`, `LAK vs NYR` on fresh, tight-timing league-tagged guides): promoted via official 3+ letter league abbreviation matching in a `vs`/`at` matchup segment with explicit league evidence, while city-only pairs (`Chicago at Detroit`) and 2-letter abbreviations (`BUF at KC`) remain safely abstained.
- **30 intentional safety abstentions (preserved at 0% false autoplay):**
  - `8` × `summary-only`, `8` × `expired-guide`, `8` × `undated-slot`, `2` × `24h-unzoned-slot`, `2` × `bare-finals`, `2` × `both-initials`.

### Independent held-out suite (unseen matchups, doubles & manual-only ranking)

- **Held-out ATP & WTA doubles (`n=18`):** `retrieved=9/9 (100%)`, `precision=8/8 (100%)`, `recall=8/9 (88.9%; 1 intentional undated-slot abstention)`, `falseAuto=0/9 (0.0%)`, `abstain=10/18`. Covers full guides, reversed partner/side orders, dated ET/UTC/CET no-EPG slots, and adversarial negatives (wrong partner, singles label, 2-player singles feed, opposite tour, French/German replays, conflicting fresh guide, and shared-surname pairs requiring full given names).
- **Held-out unseen team + soccer (`n=8`):** `retrieved=3/4`, `precision=2/2 (100%)`, `recall=2/4`, `falseAuto=0/4 (0.0%)`, `abstain=6/8`. Verifies `CHI at DET` promotion, `Chicago at Detroit` city-collision abstention, `BUF at KC` 2-letter abstention, `Football: Bayern Munchen vs Borussia Dortmund` promotion, and `College Football` / `American Football` / `Diferido` vetoes.
- **Held-out advisory manual-only likely leads & lightweight local ranking:** Replay excluded, `0` autoPlay-eligible, and deterministic local ranking `(exactSides, leagueEvidence, dateMatches, channelID)` ranked `"NFL: Bears vs Loins 12/11 10:10 AM ET"` above near-name collision `"Pears vs Loins"`.

Latency on 5,001 channels (Mac host, warm p50/p95 across all 8 sports):
- Team sports (NFL/NBA/NCAAF/MLB/NHL/Soccer): warm p50 `0.40–0.56 ms` (p95 `0.63–0.79 ms`); cold median `71.71–73.02 ms`.
- Tennis (ATP/WTA): warm p50 `1.80–1.86 ms` (p95 `2.15–2.49 ms`); cold median `41.62–42.00 ms`.
- Advisory fuzzy fallback (runs only when `verifiedTVFeeds` is empty): warm p50 `1.88 ms` (p95 `2.21 ms`).

### Remaining bottlenecks before next consolidated release

1. **Physical device evidence:** Build 16 Apple TV physical acceptance (catch-up and live singles tennis) and sanitized real-world provider titles across sports, doubles, and rescheduled events remain pending.
2. **Intentional abstention floor:** The remaining 30 deterministic abstentions on the frozen corpus require missing metadata (EPG freshness, kickoff timezone, tournament name, or full given names) that cannot be safely guessed without raising false autoplay; explicit reversible local confirmation handles those live cases on device.
3. **Consolidation:** Package and publish consolidated Build 17 IPA once Build 16 physical acceptance feedback is folded in.

### Root causes fixed in this batch

1. **Conflicting multi-timestamp channel names (7 false autoplays):** `namesKickoff` returned
   immediately on a single ISO-8601 timestamp without checking for a second numeric or named
   clock. Both `namesKickoff` and `tennisKickoff` now count every ISO, 12-hour, and 24-hour
   zoned annotation and fail closed unless total annotations == 1.
2. **Contradictory current guide veto limited to tennis (6 false autoplays):** The fresh,
   unique, contradictory current-guide veto now applies across all eight sports on tvOS while
   leaving unrelated studio shows and expired guides intact.
3. **Multilingual replays and connectors (1 false autoplay + soccer recall):** Added
   accent-folded non-event replay tokens (`repeticion`, `diferido`, `rediffusion`,
   `wiederholung`, `replica`, `reprise`, `resumen`, `retransmision`), `contra` as a matchup
   separator, and curated soccer alias support (`atletico de madrid`).
4. **Tour-prefixed single-word tournaments and 24-hour zoned kickoffs (ATP/WTA recall):**
   `WTA Finals` and `ATP Finals` now match when both the tour token and `finals` appear in
   the header (while bare `Finals:` and opposite-tour headers stay rejected). `tennisKickoff`
   and `namesKickoff` now accept explicit 24-hour zoned times and fixed/European zone
   abbreviations (`EST`, `EDT`, `CST`, `CDT`, `MST`, `MDT`, `PST`, `PDT`, `BST`, `CET`, `CEST`)
   while rejecting unzoned times.
5. **Advisory-only fuzzy evaluation:** Single-edit token matching on strong anchors >= 5 chars
   recovered 8/8 typo positives across sports but also triggered 8/8 near-name collision
   negatives (e.g., `Bakers vs Celtcis`, `Wings vs Rangres`). Fuzzy matching is not promoted
   to automatic playback.
6. **Explicit, reversible local match confirmation:** Added `TVLocalMatchConfirmationStore`
   (salted SHA-256 keys in `UserDefaults`, no channel names/URLs/credentials stored), scoped
   to `(providerID, eventID, catalogRevision, channelID)`, expiring with the event, and
   exposed via native tvOS **Confirm Match** / **Remove Confirmation** buttons on event stream
   cards. Manual playback starts and stream quality measurements never confirm an event.

## Remaining roadmap before next consolidated release

1. Complete Build 16 Apple TV physical acceptance (catch-up and live singles tennis) and
   collect additional sanitized real-world provider titles across sports, doubles, and
   rescheduled events.
2. Evaluate doubles pair parsing (four participants / `/` pair delimiters) with dedicated
   negative fixtures before opening automatic doubles playback.
3. Decide whether to surface advisory fuzzy retrieval as an explicitly labeled manual-only
   fallback section when deterministic retrieval returns zero leads, keeping autoplay gated
   strictly on deterministic evidence or explicit user confirmation.
4. Package and publish the consolidated Build 17 IPA once Build 16 physical acceptance
   feedback is folded in.

## Apple TV acceptance — pending

1. Use a live singles match whose provider title names both players, the
   tournament, and a matching zoned start time, but whose EPG has no programme.
   Tap the Sports card directly. The same event should appear in Verified Feeds
   and open without requiring All Other Streams. The expired original match is
   a fixture, not a valid live autoplay test.
2. Verify the actual players on screen. A replay or different opponent should
   not auto-start, even if the feed once played at 1080p. If available, record
   the sanitized `tv_tennis_slot_identity` reason counts.
3. Repeat the [catch-up checklist](tvos-build15.md#apple-tv-acceptance--pending)
   on the same build. No physical acceptance is implied by the host checks.
