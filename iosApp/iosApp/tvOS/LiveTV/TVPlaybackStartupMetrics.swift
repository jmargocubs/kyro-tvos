#if os(tvOS) || KYRO_SMART_STREAM_HOST_CHECKS || KYRO_STANDALONE_TESTS
import Foundation

/// Privacy-safe monotonic startup and channel-switch stage telemetry (tvOS).
///
/// Uses `DispatchTime.now().uptimeNanoseconds` exclusively (monotonic clock, never wall-clock Date).
/// Explicitly separates:
/// - `playingMotionProxyMS`: engine `.playing` motion phase (proxy only, NOT a rendered frame)
/// - `decodedDimensionsProxyMS`: `sourceVideoHeight > 0` (probed/decoded dimensions metadata only,
///   NOT proof of a rendered or presented frame)
/// - `displayLayerReadyMS`: `AetherEngine.$hasFirstFrameReadyForDisplay` (`AVPlayerLayer.isReadyForDisplay`
///   or `AVSampleBufferDisplayLayer.isReadyForDisplay` edge — the engine's genuine display-layer
///   readiness signal, though still not proof of physical scanout when no surface is mounted)
/// - `trueHardwarePresentMS`: always `nil` (AetherEngine exposes no physical scanout / `CAMetalDrawable`
///   presentation timestamp)
///
/// Never logs or stores URLs, hosts, paths, channel names, or credentials.
struct TVRelayStageMetrics: Equatable, Sendable {
    let connectMS: Double
    let redirectCount: Int
    let redirectMS: Double
    let ttfbMS: Double
}

struct TVStartupStageSnapshot: Codable, Equatable, Sendable {
    enum FrameSignalKind: String, Codable, Sendable {
        /// `AetherEngine.$hasFirstFrameReadyForDisplay` became true (`AVPlayerLayer` /
        /// `AVSampleBufferDisplayLayer.isReadyForDisplay`). Still not proof of physical pixel scanout.
        case displayLayerReady
        /// Probed/decoded video dimensions (`sourceVideoHeight > 0`) observed without a
        /// display-layer ready edge. Proxy only — NOT proof of a rendered or presented frame.
        case decodedDimensionsProxy
        /// Engine reported `.playing` motion phase without display-layer readiness or dimensions.
        case motionProxyOnly
        /// Tune did not reach playing or display-layer readiness (cancelled, superseded, or failed).
        case incomplete
    }

    let tuneID: UUID
    let generation: Int
    let wasProactiveCacheHit: Bool
    let wasEngineWarm: Bool
    let wasRelayWarm: Bool
    let transport: String
    let matchMS: Double?
    let engineInitMS: Double?
    let urlResolveMS: Double?
    let relayConnectMS: Double?
    let relayRedirectCount: Int?
    let relayRedirectMS: Double?
    let relayTTFBMS: Double?
    let engineLoadMS: Double?
    let playingMotionProxyMS: Double?
    let decodedDimensionsProxyMS: Double?
    let displayLayerReadyMS: Double?
    /// Explicitly nil/unknown: AetherEngine does not expose a physical display scanout present timestamp.
    let trueHardwarePresentMS: Double?
    let frameSignalKind: FrameSignalKind
    let superseded: Bool
    let staleCallbacksDropped: Int
}

struct TVStartupPercentileSummary: Equatable, Sendable {
    let sampleCount: Int
    let p50MS: Double
    let p95MS: Double
    let minMS: Double
    let maxMS: Double

    static func compute(_ samples: [Double]) -> TVStartupPercentileSummary? {
        guard !samples.isEmpty else { return nil }
        let sorted = samples.sorted()
        let p50Index = (sorted.count - 1) / 2
        let p95Index = min(sorted.count - 1, Int(Double(sorted.count - 1) * 0.95))
        return TVStartupPercentileSummary(
            sampleCount: sorted.count,
            p50MS: sorted[p50Index],
            p95MS: sorted[p95Index],
            minMS: sorted[0],
            maxMS: sorted[sorted.count - 1]
        )
    }
}

/// Monotonic per-tune stage tracker with generation-guarded stale-callback filtering.
final class TVStartupStageRecorder {
    private static let maxHistory = 64
    private(set) var history: [TVStartupStageSnapshot] = []
    private(set) var totalSupersededTunes = 0
    private(set) var totalStaleCallbacksDropped = 0

    private struct ActiveTune {
        let tuneID = UUID()
        let generation: Int
        let clickNanos: UInt64
        var wasProactiveCacheHit = false
        var wasEngineWarm = false
        var wasRelayWarm = false
        var transport = "direct"
        var matchMS: Double?
        var engineInitMS: Double?
        var urlResolveMS: Double?
        var relayConnectMS: Double?
        var relayRedirectCount: Int?
        var relayRedirectMS: Double?
        var relayTTFBMS: Double?
        var engineLoadMS: Double?
        var playingMotionProxyMS: Double?
        var decodedDimensionsProxyMS: Double?
        var displayLayerReadyMS: Double?
        var staleCallbacksDropped = 0
    }

    private var active: ActiveTune?

    private static func nowNanos() -> UInt64 { DispatchTime.now().uptimeNanoseconds }

    private static func elapsedMS(from start: UInt64, to end: UInt64) -> Double {
        guard end >= start else { return 0 }
        return Double(end - start) / 1_000_000.0
    }

    @discardableResult
    func beginTune(generation: Int, at nanos: UInt64 = DispatchTime.now().uptimeNanoseconds) -> UUID {
        if let previous = active {
            totalSupersededTunes += 1
            finalize(previous, superseded: true)
        }
        let next = ActiveTune(generation: generation, clickNanos: nanos)
        active = next
        return next.tuneID
    }

    func recordMatchComplete(generation: Int, proactiveCacheHit: Bool, at nanos: UInt64 = DispatchTime.now().uptimeNanoseconds) {
        guard validate(generation: generation), let start = active?.clickNanos else { return }
        active?.wasProactiveCacheHit = proactiveCacheHit
        active?.matchMS = Self.elapsedMS(from: start, to: nanos)
    }

    func recordEngineReady(generation: Int, warm: Bool, at nanos: UInt64 = DispatchTime.now().uptimeNanoseconds) {
        guard validate(generation: generation), let start = active?.clickNanos else { return }
        active?.wasEngineWarm = warm
        active?.engineInitMS = Self.elapsedMS(from: start, to: nanos)
    }

    func recordURLResolved(generation: Int, transport: String, relayWarm: Bool,
                           at nanos: UInt64 = DispatchTime.now().uptimeNanoseconds) {
        guard validate(generation: generation), let start = active?.clickNanos else { return }
        active?.transport = transport
        active?.wasRelayWarm = relayWarm
        active?.urlResolveMS = Self.elapsedMS(from: start, to: nanos)
    }

    func recordRelayMetrics(generation: Int, metrics: TVRelayStageMetrics) {
        guard validate(generation: generation) else { return }
        active?.relayConnectMS = metrics.connectMS
        active?.relayRedirectCount = metrics.redirectCount
        active?.relayRedirectMS = metrics.redirectMS
        active?.relayTTFBMS = metrics.ttfbMS
    }

    func recordEngineLoadReturned(generation: Int, at nanos: UInt64 = DispatchTime.now().uptimeNanoseconds) {
        guard validate(generation: generation), let start = active?.clickNanos else { return }
        active?.engineLoadMS = Self.elapsedMS(from: start, to: nanos)
    }

    /// Recorded when the playback engine reports `.playing` motion state (proxy only, NOT a rendered frame).
    func recordPlayingMotionProxy(generation: Int, at nanos: UInt64 = DispatchTime.now().uptimeNanoseconds) {
        guard validate(generation: generation), let start = active?.clickNanos else { return }
        if active?.playingMotionProxyMS == nil {
            active?.playingMotionProxyMS = Self.elapsedMS(from: start, to: nanos)
        }
    }

    /// Recorded when decoded/probed video dimensions (`height > 0`) become known.
    /// Explicitly a metadata proxy — NOT proof of a rendered/presented frame, and does not
    /// finalize the tune so `displayLayerReadyMS` can still be recorded.
    func recordDecodedDimensionsProxy(generation: Int, videoHeight: Int,
                                      at nanos: UInt64 = DispatchTime.now().uptimeNanoseconds) {
        guard validate(generation: generation), videoHeight > 0, let start = active?.clickNanos else { return }
        if active?.decodedDimensionsProxyMS == nil {
            active?.decodedDimensionsProxyMS = Self.elapsedMS(from: start, to: nanos)
        }
    }

    /// Recorded when `AetherEngine.$hasFirstFrameReadyForDisplay` transitions to true
    /// (`AVPlayerLayer.isReadyForDisplay` / `AVSampleBufferDisplayLayer.isReadyForDisplay`).
    @discardableResult
    func recordDisplayLayerReady(generation: Int,
                                 at nanos: UInt64 = DispatchTime.now().uptimeNanoseconds) -> TVStartupStageSnapshot? {
        guard validate(generation: generation), var current = active else { return nil }
        if current.displayLayerReadyMS == nil {
            current.displayLayerReadyMS = Self.elapsedMS(from: current.clickNanos, to: nanos)
        }
        active = nil
        return finalize(current, superseded: false)
    }

    func finishCurrent(superseded: Bool = false) -> TVStartupStageSnapshot? {
        guard let current = active else { return nil }
        active = nil
        if superseded { totalSupersededTunes += 1 }
        return finalize(current, superseded: superseded)
    }

    func displayLayerReadySummary() -> TVStartupPercentileSummary? {
        TVStartupPercentileSummary.compute(history.compactMap(\.displayLayerReadyMS))
    }

    func playingMotionProxySummary() -> TVStartupPercentileSummary? {
        TVStartupPercentileSummary.compute(history.compactMap(\.playingMotionProxyMS))
    }

    private func validate(generation: Int) -> Bool {
        guard var current = active else {
            totalStaleCallbacksDropped += 1
            return false
        }
        guard current.generation == generation else {
            current.staleCallbacksDropped += 1
            active = current
            totalStaleCallbacksDropped += 1
            return false
        }
        return true
    }

    @discardableResult
    private func finalize(_ tune: ActiveTune, superseded: Bool) -> TVStartupStageSnapshot {
        let kind: TVStartupStageSnapshot.FrameSignalKind
        if tune.displayLayerReadyMS != nil { kind = .displayLayerReady }
        else if tune.decodedDimensionsProxyMS != nil { kind = .decodedDimensionsProxy }
        else if tune.playingMotionProxyMS != nil { kind = .motionProxyOnly }
        else { kind = .incomplete }
        let snap = TVStartupStageSnapshot(
            tuneID: tune.tuneID,
            generation: tune.generation,
            wasProactiveCacheHit: tune.wasProactiveCacheHit,
            wasEngineWarm: tune.wasEngineWarm,
            wasRelayWarm: tune.wasRelayWarm,
            transport: tune.transport,
            matchMS: tune.matchMS,
            engineInitMS: tune.engineInitMS,
            urlResolveMS: tune.urlResolveMS,
            relayConnectMS: tune.relayConnectMS,
            relayRedirectCount: tune.relayRedirectCount,
            relayRedirectMS: tune.relayRedirectMS,
            relayTTFBMS: tune.relayTTFBMS,
            engineLoadMS: tune.engineLoadMS,
            playingMotionProxyMS: tune.playingMotionProxyMS,
            decodedDimensionsProxyMS: tune.decodedDimensionsProxyMS,
            displayLayerReadyMS: tune.displayLayerReadyMS,
            trueHardwarePresentMS: nil,
            frameSignalKind: kind,
            superseded: superseded,
            staleCallbacksDropped: tune.staleCallbacksDropped
        )
        history.append(snap)
        if history.count > Self.maxHistory { history.removeFirst(history.count - Self.maxHistory) }
        return snap
    }
}
#endif
