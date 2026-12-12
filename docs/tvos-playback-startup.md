# Kyro X (tvOS) — Playback Startup & Channel Switching Optimization

## Scope & Guardrails

- **Target:** tvOS only (`SiloTV`). Zero iOS behavior changes; all edits in shared files (`LiveTVModels.swift`, `LiveTVService.swift`) are `#if os(tvOS)` gated, and `LiveTVStreamRelay.swift` is already `#if os(tvOS) || KYRO_STANDALONE_TESTS`.
- **Preserved release:** Build 17 (`1.0.0/17`, commit `4711e920`, SHA-256 `030d410102b63ab543df512193167c5155f5e81bd0020070afa8d33ada54b2df`) remains live on Nullsign with Builds 16/15/14/13 retained for rollback.
- **Hard constraints honored:**
  - Zero parallel video prefetch.
  - Zero extra provider connections or concurrent stream sessions.
  - Zero live buffer fabrication, speculative keep-alive pooling, or unsafe TLS changes.
  - Zero AetherEngine or dependency modifications.
  - Zero URLs, hosts, or credentials logged or persisted in startup telemetry.

## First-Frame Signal Audit & Monotonic Stage Map

Audited `AetherEngine` public APIs (read-only) to verify what genuinely indicates frame readiness versus proxy metadata:

- **`sourceVideoHeight > 0` (`decodedDimensionsProxyMS`):** Container/decoder video dimensions metadata only — **NOT proof of a rendered or presented frame**. Recorded as an explicit proxy without finalizing the tune.
- **`playbackPhase == .playing` (`playingMotionProxyMS`):** Engine motion-state transition — **proxy only**, not a rendered frame.
- **`AetherEngine.$hasFirstFrameReadyForDisplay` (`displayLayerReadyMS`):** Existing public `@Published` property in `AetherEngine` backed by `AVPlayerLayer.isReadyForDisplay` (native path) and `AVSampleBufferDisplayLayer.isReadyForDisplay` (software path), reset to `false` on every `load()` and `stop()`, and latched `true` once per load. Wired on tvOS only via Combine in `LiveTVPlayerSession.resolveEngine()`. Per `AetherEngine`'s own contract, this is the display layer's ready-for-display edge — it still does **not** prove physical pixel scanout if no view surface is mounted.
- **`trueHardwarePresentMS`:** Explicitly **`nil` / unknown** (`AetherEngine` does not expose a physical display scanout / `CAMetalDrawable` present timestamp).

Full monotonic stage map (`DispatchTime.now().uptimeNanoseconds`, `TVPlaybackStartupMetrics.swift`):
1. `clickNanos` — tune initiation (`beginTune`).
2. `matchMS` — Sports event-to-channel match & ranking (`wasProactiveCacheHit`).
3. `engineInitMS` — `AetherLiveTVEngine` readiness (`wasEngineWarm`).
4. `urlResolveMS` — playable URL + loopback relay route registration (`transport`, `wasRelayWarm`).
5. `relayConnectMS`, `relayRedirectCount`, `relayRedirectMS`, `relayTTFBMS` — monotonic upstream connect, redirect loop, and TTFB timings observed inside `LiveTVStreamRelay`, tagged by route `token` and filtered against `tvActiveRelayToken`.
6. `engineLoadMS` — `AetherLiveTVEngine.load(...)` return (already configured with `LoadOptions(isLive: true, liveJoinProfile: .fastZap, nativeRemoteHLS: route == .hls)` via `TVLivePlaybackOptions.Buffering.fast`).
7. `playingMotionProxyMS` → `decodedDimensionsProxyMS` → `displayLayerReadyMS` (with `trueHardwarePresentMS == nil`).

## Implemented Optimizations & Race Fixes

1. **Proactive Sports cache reuse on tap (`LiveTVService.playSportsEvent`, `#if os(tvOS)`):** Reuses pre-warmed `verifiedTVFeeds` from `proactiveAssociationCache` directly instead of re-running detached matching/filtering/ranking on tap.
2. **Zero-network prewarming (`LiveTVService.prewarmSportsMatching`, `#if os(tvOS)`):** Pre-initializes the single reused `AetherLiveTVEngine` (`prewarmEngineIfNeeded()`, no audio-session claim, no network) and pre-binds `LiveTVStreamRelay` on `127.0.0.1` (`prewarmLoopbackListener()`).
3. **Relay cancellation & attribution race hardening (`LiveTVStreamRelay.swift`, `#if os(tvOS) || KYRO_STANDALONE_TESTS`):**
   - Immediate cancellation of outgoing upstream `NWConnection` + client socket in `release(_:)` and on `maximumRoutes` eviction.
   - Added `!exchange.isClosed` guards in `.ready`, `relayResponse`, `client.send`, and `pump` so a cancelled exchange can never follow a redirect or emit late metrics.
   - Token-tagged `onStageMetrics(_ token: String, _ metrics: TVRelayStageMetrics)` checked against `tvActiveRelayToken` in `LiveTVPlayerSession` so late callbacks from a superseded tune can never be attributed to the incoming tune.
   - Added `detach(_:)` in `watchForHangUp`, `fail`, and `finish` so completed/closed exchanges never accumulate in `activeExchanges`.
4. **Generation-guarded stale-callback filtering (`TVStartupStageRecorder`):** Drops late callbacks from superseded generations and maintains bounded (`<= 64`) rolling `p50`/`p95` summaries.

## Measured Host Baseline vs Optimized

Measured on macOS host (deterministic synthetic fixtures + real loopback sockets; zero live provider load):

| Check / Metric | Baseline | After | Notes |
| --- | --- | --- | --- |
| 10,002-ch Sports tap-match `p50` (`n=31`) | `2.40 ms` | `0.0004 ms` | Eliminates redundant detached match + rank on cached Sports cards |
| 10,002-ch Sports tap-match `p95` (`n=31`) | `2.55 ms` | `0.0005 ms` | O(1) cache lookup |
| Cold index build (10,002 ch) | `80.62 ms` | `80.62 ms` | Prewarmed before tap via `prewarmSportsMatching()` |
| Rapid 10-channel-switch recorder test | — | `9/10` superseded, `9/9` stale callbacks dropped | Verifies `displayLayerReady` vs `decodedDimensionsProxy` vs `motionProxyOnly` (`trueHardwarePresentMS=nil`) |
| Loopback relay cancellation & token-tag test | — | `prewarmWarm=true`, `redirectCount=1`, `ttfbMS=1.66`, `activeAfterComplete=0`, `activeAfterRelease=0`, `staleMetricsAfterCancel=0` | Real `127.0.0.1` sockets with `/redir` + `/stall` fixtures |
| Marquee radio/social host suite | — | `439/439` passed (`0` failed) | Zero regressions |

## Remaining Bottleneck Audit (Device-Gated Checkpoint)

All safe local/host client overhead is now sub-millisecond on warm paths:
- **Player initialization:** Already prewarmed before first tap (zero-network).
- **Format / initial buffering:** Already uses `LoadOptions(isLive: true, liveJoinProfile: .fastZap, nativeRemoteHLS: route == .hls)` and hardware-first decoding (`TVLivePlaybackOptions.Buffering.fast`, `.automatic`). Lowering buffer floors further risks stall/rebuffering regressions and cannot be validated without a device.
- **Upstream connection reuse:** Not safe to add speculative HTTP keep-alive pooling for IPTV origins without risking `509` / single-session lockouts on 1-connection providers.
- **No further safe host-only optimizations remain** without on-device Apple TV stage telemetry.

## Recommended Timed Apple TV Acceptance Plan

Once owner authorizes packaging/installing a future build on Apple TV:
1. **Cold first-tap Sports tune (3 events):** Launch app cold, wait for Sports Hub shelf to load, tap a live event, record stopwatch time + `TVStartupStageSnapshot` (`wasProactiveCacheHit`, `wasEngineWarm`, `wasRelayWarm`, `relayConnectMS`, `relayRedirectCount`, `relayRedirectMS`, `relayTTFBMS`, `engineLoadMS`, `playingMotionProxyMS`, `decodedDimensionsProxyMS`, `displayLayerReadyMS`).
2. **Warm channel zaps (10 switches across direct HTTPS and relayed HTTP streams):** Switch rapidly between channels (including 3 rapid back-to-back zaps within `<1s`), verify zero `509`/session-lock errors, zero stale audio/video from superseded channels, and compute `p50`/`p95` of `displayLayerReadyMS` and stage breakdown (`relayTTFBMS` vs `displayLayerReadyMS - engineLoadMS`).
3. **Bottleneck decision gate:**
   - If `relayTTFBMS` dominates → provider/DNS/redirect/CDN bound (not client-fixable without provider changes).
   - If `displayLayerReadyMS - engineLoadMS` dominates → stream GOP/keyframe cadence or `AetherEngine` fast-zap demux/decode bound (requires targeted `AetherEngine` investigation with owner approval).
