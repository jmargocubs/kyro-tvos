# tvOS Home artwork

This is a local presentation layer for Home's Live Now and Radio rows. It keeps
the existing Skyline marquee typography, focus graph, and crossfade behavior.
It does not tune streams, probe providers, or make metadata requests.

## Available and permitted sources

- Live TV's EPGProgram currently contains title, subtitle, summary, category,
  and episode text, but no image field. Home uses the currently airing title
  and channel identity; it does not search a movie database for a guessed match.
- Channel logos are provider-supplied LiveTVChannel.logoURL values. Home only
  requests HTTPS marks. A local, identity-specific graphic is the fallback.
- Radio stations carry directory favicons and IPTV station/group metadata.
  Station favicons pass the existing HTTPS sanitizer and remain a small mark;
  the station name and current track text identify each card.
- Radio album artwork remains disabled by KyroRadioAlbumArtPolicy: iTunes
  Search artwork is promotional-only, playlist covers are Spotify-hosted under
  incompatible display requirements, and the other existing sources have no
  grant for this use. Track changes alter text and local color identity only.
- Sports team logos exist on Sports game models, but Home Live Now has provider
  channels rather than a verified event-to-channel mapping. Joining those
  records here could attribute the wrong game art, so no matchup logos are
  invented.

## Loading and safety

TVHomeArtworkResolver resolves only already-loaded identity fields. There are
no artwork-specific network calls. Existing AsyncImageView / PosterImageCache
provides Nuke request coalescing, cancellation on disappearance, bounded data
loading/decode concurrency, memory limits, and a bounded disk cache. Home does
not add neighbor prefetch or increase concurrency. Existing HTTP cache policy
governs the lifetime of remote logos; local fallbacks are deterministic and
available offline. A failed or insecure logo leaves a fully rendered local
graphic rather than a blank tile.

The focus marquee's existing rest debounce controls when the backdrop changes.
Radio metadata updates refresh only the still-focused, currently playing
station's preview. Program identity includes the current guide row ID, so a
programme change changes the live artwork identity without changing the
selected channel or focus target.

## Validation boundary

Tests cover current-program identity, channel/station source sanitization,
radio track-change identity, and the disabled album-cover policy. Existing
radio/social host checks protect navigation and playback behavior. A generic
tvOS compile checks the actual SwiftUI integration. No simulator, physical
Apple TV, network artwork service, or provider credentials are used.

Visual crop, transition, and real-provider logo quality still require the
owner's Apple TV acceptance. XMLTV program images, verified sports matchup art,
and licensed radio album covers are not available to this Home resolver.

## Follow-up source audit

- **EPG/XMLTV:** `EPGProgram` in `iosApp/iosApp/LiveTV/EPG/EPGModels.swift`
  contains text and schedule times, no artwork URL or catalog identifier. The
  streaming parser in `XMLTVParser.swift` records recognized child text and
  currently does not retain a programme `<icon src>` attribute. Even if a
  particular feed supplies such a URL, this repo has no per-feed rights or
  image-kind contract distinguishing a licensed landscape still from an
  unrelated icon. It is not promoted to a playback surface without that
  provenance.
- **Silo/TMDB:** `SiloAPI+Requests.swift` and `APIv2Client+Requests.swift`
  expose TMDB search, discover and detail for movies/series. `RequestImageURL`
  builds image.tmdb.org URLs from those result paths. Silo catalog detail APIs
  request artwork for identified library content. Neither API associates a
  linear EPG programme with a TMDB/catalog ID. A title-only search on focus
  could return a same-name title or wrong episode, so Home does not issue it or
  attach its imagery.
- **Sports:** `KyroSportsTeam` carries provider-supplied team logos, dark logos
  and (for some sports) flags. The Home Live Now channel has no event ID. Sports
  channels are associated with events only by the sports discovery/confirmation
  flow. Its local confirmation store is salted and event-scoped, while Home
  has no loaded sports event schedule to resolve against; it cannot enumerate
  or safely infer a current matchup. The new fallback therefore uses only a
  broad category-level stadium illustration, never team crests for a guessed
  event.
- **Radio:** available station-specific image fields are Radio Browser
  `favicon`, custom source `tvg-logo`, or the IPTV playlist's channel logo.
  iHeart's public directory enrichment adds genre/location/call-sign fields,
  not a station artwork URL. The radio track module documents that iHeart live
  `imagePath` is internal/no grant, XMPlaylist art is Spotify-hosted, and
  iTunes Search art is restricted to store promotion; `KyroRadioAlbumArtPolicy`
  remains off. Home keeps a supplied station logo only when it is unique among
  that visible row. Reused provider-level marks are suppressed, revealing the
  station-specific local scene and text instead.

The new local scenes are deliberately genre-level art (stadium seating/field
lines, broadcast panels, music light/equalizer shapes, or seasonal ornaments).
They are deterministic Canvas drawing, not downloaded or AI-generated claims
about a particular event, programme, performer, or recording. Remote marks
continue through `AsyncImageView` and its existing Nuke pipeline; no separate
fetch/cache subsystem or extra data request was introduced.

The host checks measure logo-source resolution over a fixed 14-station fixture
before and after batching the duplicate scan (per-card scan versus one row-level
index; 31 samples, 100 repeats/sample). They do not measure remote image decode,
disk-cache hits, tvOS compositor time, or a physical focus transition. Those
remain device-gated; the shared Nuke cache is reused unchanged.

## Verified sports matchup artwork (Home Live Now)

`LiveTVService.matchupIndex` (`TVMatchupArtworkIndex`) is filled only when the
existing sports association cache stores a result (proactive or on-demand), so
Home adds no provider refresh, stream probe, or schedule fetch. A channel gets
team logos only when the event is live, the feed is high-confidence,
auto-play-eligible and non-stale, and at least one team logo URL is HTTPS (only
HTTPS logos are kept). Entries expire
with the association TTL (5 min), die on any catalog/guide revision change,
are capped at 64, and a channel claimed by two events resolves to nothing.
Absent evidence keeps the existing local fallback. Coverage therefore depends on
the owner having opened Sports (or the proactive resolver having run); Home
does not trigger it.

Still blocked (unchanged): EPG→TMDB resolution (no program ID/image field in
`EPGProgram`; XMLTV icons not retained and no per-feed rights contract) and
radio album/artist art (disabled by `KyroRadioAlbumArtPolicy`). Not implemented
this round; no rights basis established.

## EPG programme resolver and XMLTV provenance (Dec 16)

- `XMLTVParser` now keeps a programme's `<icon src>` and catalog-style
  `<episode-num system="themoviedb.org|imdb.com|thetvdb.com">` IDs as
  `EPGProgram.artworkHint` (tvOS-only field). It is in memory only: the SQLite
  guide index has fixed columns and does not persist it, so Home programmes read
  from that index have no hint until a schema change is approved. Verified with a
  scratch macOS build of the parser (icon + TMDB ID captured; plain programme nil).
- `TVProgramIdentityResolver` (pure, no I/O) matches a guide programme to a
  catalog candidate only on exact normalized title (diacritics/case/punctuation and
  a leading "the"/"a" are the sole leniency), compatible type (episode text =>
  series, Movie/Film category => movie), compatible "(YYYY)" year, and no
  ambiguity. A feed-supplied TMDB ID plus exact title wins. Sports/news/live
  categories abstain. A bare title with no type/year signal abstains.
  `scripts/run-program-identity-host-checks.sh`: 15/15 pass.
- It is **not wired to Home and no catalog search is issued.** `TVProgramArtworkPolicy`
  keeps catalog and XMLTV imagery undisplayable (both flags false). Needed to
  turn on: (1) owner confirmation that Silo's existing TMDB integration may serve
  Apple TV landscape stills, and the TMDB attribution notice
  ("This product uses the TMDB API but is not endorsed or certified by TMDB")
  added to the app; (2) a decision on which existing Silo catalog search call
  supplies candidates (`SiloAPI+Requests` TMDB search / catalog query), cached per
  programme ID with the guide window as expiry; (3) for XMLTV icons, a per-feed
  rights basis and a check that the icon is a still rather than a channel logo.
  Until then live coverage of programme artwork is 0%; the fallback is unchanged.

## Radio artwork sources (audit; terms not re-fetched this session)

Implemented/permitted today: station favicons from Radio Browser and IPTV
`tvg-logo` (already shown, deduplicated per row). Not enabled (rights): iTunes
Search art (promotional only), xmplaylist/Spotify covers (brand rules), iHeart
internal API, Cover Art Archive (images remain owners' copyright).
Options that need an owner decision, from general knowledge of these services
and **not verified against current terms**: Apple MusicKit catalog artwork (uses
the existing Apple developer account, no new spend, requires Apple's attribution
and developer token handling); Deezer public API artwork (registered-app terms
and attribution); station-published artwork in the stream itself (ICY
`StreamUrl`, HLS ID3 APIC), which is the station's own grant but is rare and
untested here; or a curated, owner-licensed image set per major station/genre.
`KyroRadioAlbumArtPolicy.isEnabled` stays false; nothing was changed.

## Home sports cache population

`TVHomeLiveRow` now primes matchup artwork on appear and on catalog revision
change: for up to 6 games already **in memory** in `TVSportsStores.hub.liveGames`
(Home never calls `loadIfNeeded`, so no provider request) it runs the existing
local `liveNowMatches` against the cached channel index, one at a time,
cancellable, utility priority. The result feeds the association cache and the
matchup index. Limitation: the hub only holds games after Live TV or Sports has
loaded it once this launch; a cold launch straight to Home shows fallbacks until
then. Loading the hub from Home would add an ESPN request, so it was not done.

## Hybrid programme artwork (Dec 16, owner-approved)

Verified capabilities: `SiloAPI.catalogPage(.search(q,type,limit))` returns library
`BrowseItem`s with `type`, `year`, `runtime`, server `backdropUrl` and
`backdropIsEpisodeStill`; `SiloAPI.requestsSearch` is the server-side TMDB search
(server holds the TMDB credentials) returning `tmdbId`, `year`, `backdropPath`
(`RequestImageURL` builds image.tmdb.org URLs). Both already ship in the app.

`TVProgramArtworkService` (tvOS): on a *focused* Live Now card, after a 350 ms rest,
and only for catalog-eligible programmes (not sport/news/live), searches the library
first, then TMDB, and accepts only `TVProgramIdentityResolver` exact matches
(ambiguity, year/type/runtime conflicts abstain). Memory cache: 96 entries, 6 h
positive / 30 min negative, one in-flight task per programme, pending waits cancelled
when focus moves. Image bytes use the existing Nuke pipeline. Failure/offline/
unauthenticated => negative entry and the existing local fallback. TMDB images carry an
"Image: TMDB" credit line; TMDB's required notice already exists in Settings >
Acknowledgements (not edited, shared with iOS). Only the title and slot length go to
the owner's own Silo server; nothing goes to IPTV providers or third parties directly.
Library-first means a TMDB lookup happens only when no library match exists.
`LiveTVProgram` gained tvOS-only `episode`/`category` so the resolver has its signals.

Not done: persisting `artworkHint` -- `EPGSQLiteSchema` is shared with iOS and a column or
`user_version` bump would force iOS guide rebuilds; needs approval. XMLTV icons remain
undisplayed (no rights basis).

Radio sources (web searches this session found no official artwork terms that
permit this use): Deezer developer guidelines page was not retrievable with an
artwork clause; TheAudioDB's terms/attribution were not found (free key is
rate-limited, higher tiers are Patreon-paid); Cover Art Archive states images are
copyrighted by their owners. None qualifies, so nothing was enabled and
`KyroRadioAlbumArtPolicy` is unchanged. Actionable: read the Deezer and TheAudioDB
terms pages directly and decide, or supply station-published artwork / a licensed set.

## Build 19 follow-up: hint persistence, hardening, radio terms (Dec 16)

This section supersedes the earlier "not persisted" notes. Those reasoned about the
SQLite guide store, which is compiled off in production (the shipping guide is the
in-memory index plus `.epgcache`).

- **Persistence:** `TVEPGArtworkHintStore` is a tvOS-only sidecar
  (`Caches/LiveTVGuideArtworkHints/<provider>.json`, versioned, atomic writes). No guide
  cache format or SQLite schema changed. Missing, corrupt or newer-version files read as
  no hints. It stores catalog IDs only, keyed by guide channel + start and checked against
  the title; icon URLs are not stored because IPTV icon URLs can contain credentials.
- **Resolver hardening:** only `S1 E10` / `E4` style text counts as episodic (feeds put
  `movie/603` or provider codes in `episode-num`); a feed TMDB ID selects only a unique
  TMDB candidate of the named type.
- **Cache scope:** programme-artwork cache keys include server and profile.
- **Tests:** `scripts/run-program-identity-host-checks.sh` covers the resolver and the
  sidecar against real files (43 checks). `KyroTVTests` compiles again (two host-only
  `@main` files needed compile guards); it has not been executed, which needs a simulator
  or device.
- **Focus-path cost** (Mac host, -O, not device timings): resolve over 28 candidates
  p50 69 us; warm sidecar read p50 0.2 us; cold load of a 20k-entry sidecar p50 59 ms,
  off the main thread.
- **Live coverage is unmeasured.** It needs the owner's signed-in Silo session and guide.

### Radio image sources, terms read Dec 16

- [TheAudioDB terms](https://www.theaudiodb.com/docs_terms_of_use.php): "You cannot publish
  apps to an appstore unless you are a paid subscriber"; free use is for development.
  Third-party content needs the owner's permission. Not used.
- [Deezer developer terms](https://cdn-content.dzcdn.net/pdf/CGU-developers.pdf): apps need
  Deezer's approval before being used online (I.1); artist photos, images and recording
  visuals are Deezer's or licensed to it and reproduction without express authorization
  is forbidden (V). Not used.
- [Wikimedia Commons](https://commons.wikimedia.org/wiki/Commons:Reusing_content_outside_Wikimedia):
  viable in principle per file, with that file's licence, author credit where required,
  and personality rights to consider. Its API
  [User-Agent policy](https://foundation.wikimedia.org/wiki/Policy:Wikimedia_Foundation_User-Agent_Policy)
  requires contact information, which is an owner choice. Not implemented.
- Station-supplied logos (Radio Browser, IPTV `tvg-logo`) remain the only radio imagery.
