# Kyro X — tvOS Known Issues and Verification Limits

## Verified at Build 12 development checkpoint

- XMPlaylist listings are not confirmed against relay audio and do not enter
  listening history. The tvOS IPTV audio path has no native timed track tags.
- Radio album-name enrichment is text-only: exact artist/title edition matching
  is required, ambiguous catalog results are discarded, and lookups do not
  fetch album cover art. Station artwork remains the fallback.
- MusicBrainz is the default album lookup and can be disabled; iTunes text lookup
  is optional and off by default. Provider errors must not interrupt playback.
- Sports automatic playback accepts only verified same-event feeds and tries at
  most three candidates at startup. A user-selected feed is tried alone; after
  playback starts, recovery does not silently retune to another channel.
- No measured claim is made for remote latency, guide frame rate, image decoding,
  or Apple TV memory. Historical host tests are not hardware measurements.
- Build 12 was not tested on a simulator or physical Apple TV. See
  `PHYSICAL-ACCEPTANCE.md` for required owner-run checks.

These are documented product limits, not newly discovered defects. Unknown
physical behavior remains unknown until tested; do not mark checklist cases as
passed without owner evidence.
