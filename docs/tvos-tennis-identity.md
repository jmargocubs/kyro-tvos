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

## Next intelligence stages

1. Grow a labeled local fixture set across sports, editions, rescheduled events,
   timezone and DST variants, ambiguous names, doubles and guide staleness.
   Score retrieval recall separately from identity precision and false autoplay;
   benchmark warm and cold paths independently.
2. Add an explicit, reversible local **Confirm this match** action. Scope feedback
   to the provider, event and catalog generation; expire it with the event.
   Do not turn manual starts or passive quality measurements into labels.
3. Compare native token-distance or an on-device model as candidate retrieval
   aids against that corpus. Keep deterministic conflict checks and abstain
   on ambiguous identity; no provider data leaves the device. Ship a fuzzy or
   ML path only if it increases recall without increasing false autoplay.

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
