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

### Baseline (Build 16) vs. Post-fix (Mac host fixtures, not Apple TV telemetry)

| Metric | Baseline (Build 16, 177 synthetic) | Post-fix (183 synthetic) |
| --- | --- | --- |
| Sanitized owner evidence (n=1) | 1/1 retrieved, 1/1 precision, 0/0 false autoplay | 1/1 retrieved, 1/1 precision, 0/0 false autoplay |
| Retrieval recall (synthetic) | 96/105 (91.4%) | 100/109 (91.7%) |
| Identity precision (synthetic) | 56/70 (80.0%) | 66/66 (100.0%) |
| Identity recall (synthetic) | 56/105 (53.3%) | 66/109 (60.6%) |
| False autoplay (synthetic) | 14/72 (19.4%) | 0/74 (0.0%) |
| Abstention (synthetic) | 107/177 (60.5%) | 117/183 (63.9%) |
| Advisory fuzzy retrieval delta | +8 TP / +8 FP (50% precision) | +8 TP / +8 FP (50% precision) |

Latency on 5,001 channels (Mac host, warm p50/p95 across all 8 sports):
- Team sports (NFL/NBA/NCAAF/MLB/NHL/Soccer): warm p50 `0.43–0.46 ms` (p95 `0.57–0.81 ms`); cold median `71.45–94.68 ms`.
- Tennis (ATP/WTA): warm p50 `1.78–1.95 ms` (p95 `2.10–2.48 ms`); cold median `41.96–44.66 ms`.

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
