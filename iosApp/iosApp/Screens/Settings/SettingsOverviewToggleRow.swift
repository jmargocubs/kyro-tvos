#if os(iOS)
import SwiftUI

struct SettingsOverviewToggleRow: View {
    let title: String
    let subtitle: String
    let systemImage: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 14) {
                SettingsIconTile(systemImage: systemImage)

                Text(title)
                    .foregroundStyle(Color.kyroOnSurface)
            }
        }
        .tint(.kyroSwitchOn)
        .accessibilityLabel(title)
        .accessibilityHint(subtitle)
    }
}
#endif
