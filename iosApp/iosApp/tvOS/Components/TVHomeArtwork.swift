#if os(tvOS)
import SwiftUI

/// Home artwork that uses readable channel/station identity rather than
/// enlarging a small logo into imaginary programme or album art.
struct TVHomeArtworkIdentity: Equatable, Identifiable {
    enum Kind: String { case live, radio }
    fileprivate enum Scene { case sports, holiday, broadcast, music }

    let id: String
    let kind: Kind
    let title: String
    let detail: String
    let category: String
    let markURL: URL?
    var matchup: TVMatchupArtwork? = nil
    var still: TVProgramArtwork? = nil

    fileprivate var scene: Scene {
        let text = "\(title) \(detail) \(category)".folding(options: [.diacriticInsensitive, .caseInsensitive],
                                                                 locale: .current)
        if text.contains("christmas") || text.contains("holiday") { return .holiday }
        if kind == .live, ["sport", "tennis", "football", "hockey", "basketball", "baseball"]
            .contains(where: { text.contains($0) }) { return .sports }
        return kind == .live ? .broadcast : .music
    }

    static func live(channel: LiveTVChannel, program: LiveTVProgramPair, matchup: TVMatchupArtwork? = nil,
                     still: TVProgramArtwork? = nil) -> Self {
        let current = program.current
        return .init(id: "live:\(channel.id):\(current?.id ?? "channel"):\(matchup?.eventID ?? "-"):\(still?.url.lastPathComponent ?? "-")",
                     kind: .live, title: current?.title ?? channel.category,
                     detail: channel.name, category: channel.category,
                     markURL: secure(channel.logoURL), matchup: matchup, still: still)
    }

    static func radio(station: KyroRadioStation, track: KyroRadioTrack?, suppressSharedLogo: Bool = false) -> Self {
        let tags = station.tags.prefix(3).map(\.capitalized).joined(separator: " · ")
        let trackText = track.map { [$0.title, $0.artist].compactMap { $0 }.joined(separator: " · ") }
        let trackIdentity = track.map { [$0.title, $0.artist ?? ""].joined(separator: "|") } ?? "station"
        return .init(id: "radio:\(station.id):\(trackIdentity)",
                     kind: .radio, title: trackText ?? (tags.isEmpty ? station.name : tags),
                     detail: station.name,
                     category: station.iptv?.category ?? station.customGroup ?? "Radio",
                     markURL: suppressSharedLogo ? nil : station.favicon.flatMap(KyroRadioArtworkAddress.secure))
    }

    private static func secure(_ url: URL?) -> URL? {
        guard let url, url.scheme?.lowercased() == "https", url.host != nil else { return nil }
        return url
    }

    /// Stable palette choice; Swift's hashValue is randomized between launches.
    fileprivate var palette: [Color] {
        let identityText = "\(title) \(detail) \(category)".folding(options: [.diacriticInsensitive, .caseInsensitive],
                                                                     locale: .current)
        if identityText.contains("christmas") || identityText.contains("holiday") {
            return [0x7D1837, 0x1E1933, 0xE4B75E].map {
                Color(red: Double(($0 >> 16) & 255) / 255,
                      green: Double(($0 >> 8) & 255) / 255, blue: Double($0 & 255) / 255)
            }
        }
        let value = id.utf8.reduce(UInt32(2_166_136_261)) { ($0 ^ UInt32($1)) &* 16_777_619 }
        let palettes: [[UInt32]] = [
            [0x123B68, 0x11182F, 0x38B6C8], [0x552D78, 0x17172F, 0xF0789B],
            [0x176A61, 0x102C3A, 0x8BCB83], [0x9B4D24, 0x32192A, 0xFFC46B],
            [0x344F9B, 0x171A3D, 0x70B8FF], [0x8D315B, 0x29172F, 0xFF9B83],
            [0x51662D, 0x192A2A, 0xD4C66A], [0x3B5265, 0x171D31, 0xB0C8E4],
        ]
        return palettes[Int(value % UInt32(palettes.count))].map {
            Color(red: Double(($0 >> 16) & 255) / 255,
                  green: Double(($0 >> 8) & 255) / 255, blue: Double($0 & 255) / 255)
        }
    }
}

enum TVHomeArtworkResolver {
    static func live(channel: LiveTVChannel, program: LiveTVProgramPair,
                     matchup: TVMatchupArtwork? = nil, still: TVProgramArtwork? = nil) -> TVHomeArtworkIdentity {
        .live(channel: channel, program: program, matchup: matchup, still: still)
    }

    static func radio(station: KyroRadioStation, track: KyroRadioTrack?, suppressSharedLogo: Bool = false) -> TVHomeArtworkIdentity {
        // Existing album-cover sources are disabled by the Radio rights policy.
        .radio(station: station, track: track, suppressSharedLogo: suppressSharedLogo)
    }
}

/// Dynamic, offline-safe artwork shared by Home cards and the focus marquee.
struct TVHomeIdentityArtwork: View {
    let identity: TVHomeArtworkIdentity
    var isHero = false

    var body: some View {
        GeometryReader { proxy in
            let palette = identity.palette
            let shape = RoundedRectangle(cornerRadius: isHero ? 0 : 18, style: .continuous)
            ZStack(alignment: .leading) {
                LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing)
                if let still = identity.still {
                    AsyncImageView(url: still.url.absoluteString, targetSize: proxy.size,
                                   contentMode: .fill, placeholderStyle: .clear, placeholderSymbol: nil)
                        .frame(width: proxy.size.width, height: proxy.size.height).clipped()
                    LinearGradient(colors: [.black.opacity(0.78), .black.opacity(0.12)],
                                   startPoint: .leading, endPoint: .trailing)
                    if still.source == .tmdb {
                        Text("Image: TMDB")
                            .font(.system(size: 10, weight: .medium)).foregroundStyle(.white.opacity(0.55))
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .padding(8)
                    }
                }
                Circle()
                    .fill(palette[2].opacity(0.32))
                    .frame(width: proxy.size.height * 1.65)
                    .blur(radius: proxy.size.height * 0.22)
                    .offset(x: proxy.size.width * 0.48, y: proxy.size.height * 0.32)
                cinematicScene(in: proxy.size, accent: palette[2]).opacity(identity.still == nil ? 0.38 : 0)
                diagonalTexture(in: proxy.size).opacity(0.12)
                HStack(spacing: 0) {
                    if isHero {
                        Spacer(minLength: proxy.size.width * 0.47)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(identity.kind == .live ? "LIVE NOW" : "RADIO",
                                  systemImage: identity.kind == .live ? "dot.radiowaves.left.and.right" : "radio")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .tracking(1.5).foregroundStyle(.white.opacity(0.78))
                            Text(identity.title)
                                .font(.system(size: 21, weight: .bold, design: .rounded))
                                .lineLimit(2).minimumScaleFactor(0.72).foregroundStyle(.white)
                            Text(identity.detail.isEmpty ? identity.category : identity.detail)
                                .font(.system(size: 13, weight: .medium))
                                .lineLimit(1).foregroundStyle(.white.opacity(0.76))
                        }
                        .frame(maxWidth: proxy.size.width * 0.68, alignment: .leading)
                    }
                    Spacer(minLength: 4)
                    brandMark(side: min(proxy.size.height * (isHero ? 0.52 : 0.56), proxy.size.width * 0.30))
                }
                .padding(.horizontal, proxy.size.width * 0.055)
                .padding(.vertical, proxy.size.height * 0.10)
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(isHero ? 0.08 : 0.12)))
        }
        .accessibilityHidden(true)
    }

    private func brandMark(side: CGFloat) -> some View {
        let displaySide = isHero ? min(side, 160) : side
        return ZStack {
            RoundedRectangle(cornerRadius: displaySide * 0.16, style: .continuous)
                .fill(.black.opacity(0.19))
                .overlay(RoundedRectangle(cornerRadius: displaySide * 0.16, style: .continuous)
                    .strokeBorder(.white.opacity(0.13)))
            if let matchup = identity.matchup {
                HStack(spacing: displaySide * 0.06) {
                    ForEach([matchup.awayLogo, matchup.homeLogo].compactMap { $0 }, id: \.absoluteString) { url in
                        AsyncImageView(url: url.absoluteString,
                                       targetSize: CGSize(width: displaySide * 0.4, height: displaySide * 0.4),
                                       contentMode: .fit, placeholderStyle: .clear, placeholderSymbol: nil)
                            .frame(width: displaySide * 0.4, height: displaySide * 0.4)
                    }
                }
                .padding(displaySide * 0.08)
            } else if let url = identity.markURL {
                AsyncImageView(url: url.absoluteString, targetSize: CGSize(width: displaySide * 0.72, height: displaySide * 0.72),
                               contentMode: .fit, placeholderStyle: .clear, placeholderSymbol: nil)
                    .padding(displaySide * 0.12)
            } else {
                Image(systemName: identity.kind == .live ? "tv" : "waveform")
                    .font(.system(size: displaySide * 0.32, weight: .medium)).foregroundStyle(.white.opacity(0.82))
            }
        }
        .frame(width: displaySide, height: displaySide)
    }

    private func diagonalTexture(in size: CGSize) -> some View {
        Canvas { context, canvas in
            var path = Path()
            stride(from: -canvas.width, through: canvas.width * 1.5, by: max(22, canvas.height * 0.22)).forEach { x in
                path.move(to: CGPoint(x: x, y: canvas.height))
                path.addLine(to: CGPoint(x: x + canvas.height * 0.62, y: 0))
            }
            context.stroke(path, with: .color(.white), lineWidth: max(1, canvas.height * 0.006))
        }
        .allowsHitTesting(false)
    }

    /// Locally drawn, category-level scenery gives the fallback a cinematic sense of depth without
    /// claiming that a generic stadium or music scene depicts a particular event or recording.
    private func cinematicScene(in size: CGSize, accent: Color) -> some View {
        return Canvas { context, canvas in
            let width = canvas.width
            let height = canvas.height
            let ground = height * 0.72
            for origin in [width * 0.24, width * 0.78] {
                var beam = Path()
                beam.move(to: CGPoint(x: origin - width * 0.025, y: 0))
                beam.addLine(to: CGPoint(x: origin + width * 0.025, y: 0))
                beam.addLine(to: CGPoint(x: origin + width * 0.28, y: ground))
                beam.addLine(to: CGPoint(x: origin - width * 0.28, y: ground))
                beam.closeSubpath()
                context.fill(beam, with: .linearGradient(
                    Gradient(colors: [.white.opacity(0.16), .clear]),
                    startPoint: CGPoint(x: origin, y: 0), endPoint: CGPoint(x: origin, y: ground)))
            }

            switch identity.scene {
            case .sports:
                for row in 0..<5 {
                    let y = height * (0.46 + Double(row) * 0.065)
                    var seats = Path()
                    seats.move(to: CGPoint(x: width * 0.05, y: y))
                    seats.addQuadCurve(to: CGPoint(x: width * 0.95, y: y),
                                       control: CGPoint(x: width * 0.5, y: y - height * 0.18))
                    context.stroke(seats, with: .color(.white.opacity(0.16 - Double(row) * 0.018)), lineWidth: 2)
                }
                var field = Path()
                field.move(to: CGPoint(x: width * 0.08, y: height * 0.92))
                field.addQuadCurve(to: CGPoint(x: width * 0.92, y: height * 0.92),
                                   control: CGPoint(x: width * 0.5, y: height * 0.66))
                context.stroke(field, with: .color(.white.opacity(0.28)), lineWidth: 3)
                for fraction in [0.28, 0.42, 0.58, 0.72] {
                    var line = Path()
                    line.move(to: CGPoint(x: width * fraction, y: height * 0.8))
                    line.addLine(to: CGPoint(x: width * (0.5 + (fraction - 0.5) * 0.55), y: height * 0.96))
                    context.stroke(line, with: .color(.white.opacity(0.18)), lineWidth: 2)
                }
            case .holiday:
                for ornament in 0..<7 {
                    let x = width * (0.16 + Double(ornament) * 0.115)
                    let y = height * (0.34 + Double((ornament * 3) % 5) * 0.085)
                    var thread = Path()
                    thread.move(to: CGPoint(x: x, y: y - height * 0.11))
                    thread.addLine(to: CGPoint(x: x, y: y))
                    context.stroke(thread, with: .color(.white.opacity(0.34)), lineWidth: 1.5)
                    let ball = CGRect(x: x - height * 0.035, y: y, width: height * 0.07, height: height * 0.07)
                    context.fill(Path(ellipseIn: ball), with: .color(accent.opacity(0.68)))
                    context.stroke(Path(ellipseIn: ball), with: .color(.white.opacity(0.54)), lineWidth: 1)
                }
            case .music:
                for bar in 0..<34 {
                    let x = width * (0.08 + Double(bar) * 0.025)
                    let wave = abs(sin(Double(bar) * 0.63 + Double(identity.id.utf8.first ?? 0)))
                    let barHeight = height * (0.08 + wave * 0.25)
                    let rect = CGRect(x: x, y: height * 0.78 - barHeight / 2,
                                      width: max(2, width * 0.008), height: barHeight)
                    context.fill(Path(roundedRect: rect, cornerRadius: width * 0.004),
                                 with: .color(accent.opacity(0.34)))
                }
            case .broadcast:
                for panel in 0..<4 {
                    let rect = CGRect(x: width * (0.18 + Double(panel) * 0.17), y: height * 0.43,
                                      width: width * 0.14, height: height * 0.22)
                    context.fill(Path(roundedRect: rect, cornerRadius: height * 0.025),
                                 with: .color(accent.opacity(0.12)))
                    context.stroke(Path(roundedRect: rect, cornerRadius: height * 0.025),
                                   with: .color(.white.opacity(0.20)), lineWidth: 1.5)
                }
            }
        }
        .allowsHitTesting(false)
    }
}
#endif
