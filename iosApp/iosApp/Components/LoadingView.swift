import SwiftUI

/// Full-screen loading indicator.
struct LoadingView: View {
    var message: String? = nil
    var usesPageBackground = false

    var body: some View {
        ZStack {
            if usesPageBackground {
                KyroPageBackdrop()
            } else {
                Color.kyroBackground.ignoresSafeArea()
            }

            VStack(spacing: 20) {
                AppWordmarkView(placement: .loading)

                ProgressView()
                    .tint(.kyroOnSurface)
                    .scaleEffect(1.2)

                if let message {
                    Text(message)
                        .font(.kyroCaption)
                        .foregroundColor(.kyroSecondaryText)
                }
            }
        }
    }
}
