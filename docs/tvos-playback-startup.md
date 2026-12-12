# Kyro X (tvOS) — Playback Startup & Channel Switching Optimization

## Scope & Guardrails

- **Target:** tvOS only (`SiloTV`). No iOS edits.
- **Preserved release:** Build 17 (`1.0.0/17`, commit `4711e920`, SHA-256 `030d410102b63ab543df512193167c5155f5e81bd0020070afa8d33ada54b2df`) remains live on Nullsign with Builds 16/15/14/13 retained for rollback.
- **Hard constraints honored:**
  - Zero parallel video prefetch.
  - Zero extra provider connections or concurrent stream sessions.
  - Zero live buffer fabrication or unsafe TLS changes.
  - Zero URLs, hosts, or credentials logged or persisted in startup telemetry.

## Monotonic Click-to-First-Rendered-Frame Stage Map

Implemented in `iosApp/iosApp/tvOS/LiveTV/TVPlaybackStartupMetrics.swift`, wired through `LiveTVModels.swift`, `LiveTVService.swift`, and `LiveTVStreamRelay.swift`:

1. `clickNanos` (`DispatchTime.now().uptimeNanoseconds`) — tap/tune initiation (`beginTune`).
2. `matchMS` — Sports event-to-channel match & ranking (`wasProactiveCacheHit` flag).
3. `engineInitMS` — `AetherLiveTVEngine` readiness (`wasEngineWarm` flag).
4. `urlResolveMS` — playable URL + loopback relay route registration (`transport`, `wasRelayWarm`).
5. `relayConnectMS`, `relayRedirectCount`, `relayRedirectMS`, `relayTTFBMS` — monotonic upstream socket connect, HTTP redirect loop, and first-byte timings observed inside `LiveTVStreamRelay` (loopback-relayed streams only; zero URLs/hosts/credentials).
6. `engineLoadMS` — `AetherLiveTVEngine.load(...)` return (already configured with `LoadOptions(isLive: true, liveJoinProfile: .fastZap)` via `TVLivePlaybackOptions.Buffering.fast`).
7. `playingMotionProxyMS` — engine `.playing` state transition. Explicitly tagged `.motionProxyOnly` when no decoded frame has arrived yet.
8. `firstRenderedFrameMS` — recorded **only** when decoded video frame dimensions (`smartStreamMeasurement.height > 0`) are confirmed while playing, tagged `.decodedVideoFrame`.

Each tune increments a monotonic `generation` token. Any late callback from a superseded tune is dropped and counted (`staleCallbacksDropped`, `totalSupersededTunes`).

## Implemented Optimizations (Batched Pass)

1. **Proactive Sports cache reuse on tap (`LiveTVService.playSportsEvent`):**
   - Previously, tapping a Sports card re-ran detached `sportsStreamMatches`, guide-key lookup, `tvConfirmedSportsMatches`, and `tvRankSportsFeeds` even when `KyroSportsLiveNowModel` had already populated `proactiveAssociationCache`.
   - Now checks `proactiveAssociationCache` first on tvOS and reuses pre-warmed `verifiedTVFeeds` directly; populates the cache on cold miss.
2. **Zero-network prewarming (`LiveTVService.prewarmSportsMatching`):**
   - Pre-initializes the single reused `AetherLiveTVEngine` (`playerSession.prewarmEngineIfNeeded()`, no audio session claim, no network/provider calls).
   - Pre-binds `LiveTVStreamRelay.shared.prewarmLoopbackListener()` on `127.0.0.1` only (zero upstream/provider connections), eliminating cold listener bind latency on first tap.
3. **Immediate outgoing upstream cancellation on channel switch (`LiveTVStreamRelay.release`):**
   - Tracks active `Exchange` instances by route token and immediately cancels the outgoing token's upstream `NWConnection` and client socket when `release(_:)` is called on zap.
   - Frees single-session IPTV provider slots before the incoming channel connects, avoiding `509` / session-lock stalls during rapid channel switching.
4. **Stale-callback hardening (`TVStartupStageRecorder`):**
   - Generation-guarded stage recording drops late callbacks from superseded tunes and tracks bounded (`<= 64`) rolling `p50`/`p95` summaries.

## Measured Host Baseline vs Optimized

Measured via `bash scripts/run-sports-broadcast-ranking-host-checks.sh` (synthetic 10,002-channel catalog, `n=31` samples, macOS host):

| Metric | Baseline (Uncached) | Optimized (Proactive Cache) | Notes |
| --- | --- | --- | --- |
| Tap-to-match `p50` (`n=31`, 10,002 ch) | `2.48 ms` | `0.0004 ms` | Eliminates redundant detached match + rank work on cached Sports cards |
| Tap-to-match `p95` (`n=31`, 10,002 ch) | `2.70 ms` | `0.0005 ms` | Bounded by O(1) cache lookup |
| Cold index build (10,002 ch) | `86.00 ms` | `86.00 ms` | Already prewarmed before tap via `prewarmSportsMatching()` |
| Rapid 10-channel-switch cancellation | — | `9/10` superseded, `9/9` stale callbacks dropped | Verifies generation guard & `decodedVideoFrame` vs `motionProxyOnly` separation |

## Host vs Apple TV / Live Provider Limitations

- **What host benchmarks measure:** Swift matching/ranking CPU time, proactive cache lookup, and recorder/cancellation state-machine correctness.
- **What host benchmarks cannot measure:** Real-world DNS resolution, TLS handshake, IPTV redirect hops, origin/CDN TTFB, MPEG-TS/HLS keyframe GOP wait (often 1–4s on live IPTV broadcasts), hardware VideoToolbox decode, and Apple TV display-layer presentation latency.
- **No false latency promises:** While local client overhead is now sub-millisecond on warm paths, end-to-end click-to-first-rendered-frame time on Apple TV remains bounded by provider TTFB and stream GOP/keyframe cadence. Meeting `<=2s` (or `1s` stretch) depends on provider-side delivery and requires timed on-device measurement on Apple TV.

## Next Highest-Impact Opportunities (Device-Gated)

1. **True hardware first-present callback in `AetherEngine`:** Expose the exact `AVSampleBufferDisplayLayer` / Metal first-frame presentation timestamp from `AetherLiveTVEngine` so `firstRenderedFrameMS` does not rely on `smartStreamMeasurement.height > 0` polling cadence.
2. **Timed on-device Apple TV stage capture:** After a future authorized build is installed on Apple TV, collect anonymized `TVStartupStageSnapshot` stage splits (`relayConnectMS`, `relayRedirectMS`, `relayTTFBMS`, `engineLoadMS`, `playingMotionProxyMS`, `firstRenderedFrameMS`) across 10+ cold and warm zaps to pinpoint whether remaining latency is provider TTFB, redirect chains, or demux/keyframe wait.
3. **Direct vs relay fast-path audit on device:** Compare `relayTTFBMS` against direct `AetherLiveTVEngine` HTTP load on streams that do not require custom headers or redirect handling, while keeping single-connection discipline intact.
