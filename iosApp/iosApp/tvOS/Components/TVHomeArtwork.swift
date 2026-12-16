#if os(tvOS)
import SwiftUI

/// Home artwork that uses readable channel/station identity rather than
/// enlarging a small logo into imaginary programme or album art.
struct TVHomeArtworkIdentity: Equatable, Identifiable {
    enum Kind: String { case live, radio }

    let id: String
    let kind: Kind
    let title: String
    let detail: String
    let category: String
    let markURL: URL?

    static func live(channel: LiveTVChannel, program: LiveTVProgramPair) -> Self {
        let current = program.current
        return .init(id: "live:\(channel.id):\(current?.id ?? "channel")",
                     kind: .live, title: current?.title ?? channel.category,
                     detail: channel.name, category: channel.category,
                     markURL: secure(channel.logoURL))
    }

    static func radio(station: KyroRadioStation, track: KyroRadioTrack?) -> Self {
        let tags = station.tags.prefix(3).map(\.capitalized).joined(separator: " · ")
        let trackText = track.map { [$0.title, $0.artist].compactMap { $0 }.joined(separator: " · ") }
        let trackIdentity = track.map { [$0.title, $0.artist ?? ""].joined(separator: "|") } ?? "station"
        return .init(id: "radio:\(station.id):\(trackIdentity)",
                     kind: .radio, title: trackText ?? (tags.isEmpty ? station.name : tags),
                     detail: station.name,
                     category: station.iptv?.category ?? station.customGroup ?? "Radio",
                     markURL: station.favicon.flatMap(KyroRadioArtworkAddress.secure))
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
    static func live(channel: LiveTVChannel, program: LiveTVProgramPair) -> TVHomeArtworkIdentity {
        .live(channel: channel, program: program)
    }

    static func radio(station: KyroRadioStation, track: KyroRadioTrack?) -> TVHomeArtworkIdentity {
        // Existing album-cover sources are disabled by the Radio rights policy.
        .radio(station: station, track: track)
    }
}

/// Dynamic, offline-safe artwork shared by Home cards and the focus marquee.
struct TVHomeIdentityArtwork: View {
    let identity: TVHomeArtworkIdentity
    var isHero = false

    var body: some View {
        GeometryReader { proxy in
            let shape = RoundedRectangle(cornerRadius: isHero ? 0 : 18, style: .continuous)
            ZStack(alignment: .leading) {
                LinearGradient(colors: identity.palette, startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle()
                    .fill(identity.palette[2].opacity(0.32))
                    .frame(width: proxy.size.height * 1.65)
                    .blur(radius: proxy.size.height * 0.22)
                    .offset(x: proxy.size.width * 0.48, y: proxy.size.height * 0.32)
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
            if let url = identity.markURL {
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
}
#endif
