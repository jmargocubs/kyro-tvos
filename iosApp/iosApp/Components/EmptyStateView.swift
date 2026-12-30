import SwiftUI

/// Displays a placeholder when a list or grid has no content.
struct EmptyStateView: View {
    let icon: String
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                #if os(tvOS)
                .font(.system(size: 72))
                #else
                .font(.system(size: 44))
                #endif
                .foregroundColor(.kyroOnSurface.opacity(0.3))

            Text(title)
                .font(.kyroSubheadline)
                .foregroundColor(.kyroOnSurface)

            if let subtitle {
                Text(subtitle)
                    .font(.kyroCaption)
                    .foregroundColor(.kyroSecondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, KyroLayout.largePadding)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
