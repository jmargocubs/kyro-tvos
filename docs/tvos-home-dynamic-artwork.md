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
