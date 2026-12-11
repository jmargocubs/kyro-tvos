# Kyro X tvOS Build 15 — catch-up acceptance fix

The owner reported that Build 14 did not show catch-up badges, rewind from live,
or Start from Beginning on known catch-up channels. Build 14's speed improvement
was not established on the Apple TV. This is a correction to the Build 13
feature, not a local DVR or a change to the playback engine.

## Root causes found in the shipped code

- The catalog model collapsed unknown and explicitly disabled archive flags.
  The cold snapshot also retained only the number of archive days, so it lost
  an advertised archive when the provider omitted its retention window. The
  UI then used retention and a known panel clock even to decide whether to
  show a badge or ask for listings.
- A clock could only come from a full catalog refresh or from agreement in
  previously fetched listings. Older cached accounts were often stuck behind
  the gate. The player also consulted a different guide path from the banner
  for the current programme, and the in-player guide could discard provider
  entries that overlapped guide entries.
- A Start Over URL requested the entire scheduled duration, including unaired
  time. A strict provider can reject that URL even when it serves the elapsed
  window.

Build 15 preserves positive, negative and missing flags across a restart.
Catalog capability can show a badge before any particular programme is
playable. Only a bounded lookup on an addressed Xtream channel can add missing
programme evidence. A provider that omits retention must explicitly list the
requested programme; a negative flag is not overridden. Clock recovery uses
the account or matching provider timestamps, not the Apple TV's time zone.
Rewind and Start from Beginning use the same channel's archive and request
only elapsed minutes. M3U catch-up templates remain unsupported. No provider
credentials or live owner response were inspected.

## Apple TV acceptance — pending

1. Upgrade from Build 14. Check a known Xtream catch-up channel via All
   Channels, Favorites/Recent, guide, and full-screen player. Check once before
   and once after tuning or refreshing the catalog, to cover old cached rows.
2. During a programme at least one minute in, press Select. Check Rewind and
   Start from Beginning. Confirm the former moves back within the elapsed
   archive and the latter plays the start of the actual programme.
3. Seek both directions in replay, open an earlier programme, and choose
   Return to Live. Confirm the same channel returns and Siri Remote navigation
   still works. Compare time-to-first-picture with Build 14 if possible.
4. Try a live-only feed, a programme the provider denies, and an unsupported
   M3U source. Verify none pretends to have a seekable live buffer; unavailable
   archive requests should explain the failure and allow returning to live.

Record the IPA checksum, tvOS version, a sanitized channel/provider type and
the result of each check. Do not share stream URLs, account details or raw
provider payloads.
