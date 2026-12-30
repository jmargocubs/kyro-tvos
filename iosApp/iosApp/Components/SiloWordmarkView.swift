import SwiftUI

/// Referential Silo Server wordmark only.
///
/// Silo Media L.L.C. trademarks are not Kyro X's identity. Use this view when
/// the UI must truthfully point at Silo (for example a "Connect to Silo"
/// affordance or a server-type badge). For the app's own chrome, use
/// ``AppWordmarkView`` / ``TVKyroWordmarkView`` instead.
///
/// See `TRADEMARK.md` (referential use of unmodified Silo marks is allowed;
/// using them as this app's logo is not).
struct SiloWordmarkView: View {
    var width: CGFloat = 150
    var subtitle: String? = nil

    var body: some View {
        VStack(spacing: 8) {
            Image("SiloWordmark")
                .resizable()
                .scaledToFit()
                .frame(width: width)
                .accessibilityLabel("Silo")

            if let subtitle {
                Text(subtitle)
                    .font(.kyroCaption)
                    .foregroundColor(.kyroSecondaryText)
                    .tracking(2)
            }
        }
    }
}
