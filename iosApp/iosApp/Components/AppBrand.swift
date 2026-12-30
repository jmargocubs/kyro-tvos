import SwiftUI

/// The app's own name, as users read it.
///
/// This is Kyro X's product identity only. The backend is still Silo Server, so
/// server terminology ("Silo server", "Silo password"), network contracts,
/// device names sent to the server, and internal wire identifiers never use it.
enum AppBrand {
    /// Short name for chrome, accessibility, and Springboard-sized copy.
    static let name = "Kyro X"
    /// Full product name for docs-facing and about-style copy.
    static let productName = "Kyro X"
}

/// The app's wordmark wherever a screen identifies the app (not the server).
///
/// All platforms use Kyro artwork. Silo logo/wordmark assets are reserved for
/// truthful referential UI (see ``SiloWordmarkView``).
struct AppWordmarkView: View {
    enum Placement {
        /// The Home header, sharing a 44pt row with icon buttons.
        case compactHeader
        /// First-run and account screens' top bar.
        case topBar
        /// Centred above a loading spinner.
        case loading
    }

    let placement: Placement

    var body: some View {
        #if os(tvOS)
        TVKyroWordmarkView(width: kyroWidth)
        #elseif os(iOS)
        // The C3 image carries its glow inside the frame: letters fill about
        // 94% of its width and 78% of its height. Widths are chosen for letter
        // height (about 20, 25 and 33pt), close to the old mark's weight.
        Image(KyroBrand.wordmarkImageName)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: kyroWidth)
            .accessibilityLabel(AppBrand.name)
        #else
        Image("KyroXWordmark")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: kyroWidth)
            .accessibilityLabel(AppBrand.name)
        #endif
    }

    private var kyroWidth: CGFloat {
        #if os(tvOS)
        switch placement {
        case .compactHeader: 220
        case .topBar: 280
        case .loading: 360
        }
        #elseif os(iOS)
        switch placement {
        case .compactHeader: 94
        case .topBar: 118
        case .loading: 156
        }
        #else
        switch placement {
        case .compactHeader: 96
        case .topBar: 120
        case .loading: 160
        }
        #endif
    }
}
