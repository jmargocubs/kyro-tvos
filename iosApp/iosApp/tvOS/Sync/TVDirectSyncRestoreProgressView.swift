#if os(tvOS)
import SwiftUI

struct TVDirectPairingView: View {
    @State private var receiver = TVDirectSyncReceiver()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 26) {
            Text("Direct Sync").font(.title)
            Text("Pairing check only. No settings, accounts or credentials will be copied.")
                .foregroundStyle(.secondary)
            switch receiver.phase {
            case .idle:
                ProgressView("Starting local pairing…")
            case .waiting(let bytes):
                if let image = TVLiveTVPairingView.qrImage(for: String(decoding: bytes, as: UTF8.self)) {
                    Image(uiImage: image).interpolation(.none).resizable().frame(width: 410, height: 410)
                        .padding(32).background(.white).accessibilityLabel("Direct Sync pairing QR code")
                    Text("On the same network, scan with Direct Sync in Kyro X on iPhone. Expires in two minutes.")
                } else {
                    Text("Could not display the pairing code.")
                }
            case .compare(let code):
                Text("Compare all six digits on both screens.")
                Text(code).font(.system(size: 90, weight: .bold, design: .monospaced))
                Button("Codes match") { receiver.confirm() }
            case .confirming:
                ProgressView("Waiting for iPhone confirmation…")
            case .paired:
                Text("Both devices confirmed the code. Pairing ended without transferring data.")
            case .failed, .expired:
                Text(receiver.phase == .expired ? "Pairing expired." : "Could not verify pairing. Check the network and try again.")
                Button("New pairing code") { receiver.start() }
            }
            Button(receiver.phase == .paired ? "Done" : "Cancel") { receiver.stop(); dismiss() }
        }
        .multilineTextAlignment(.center)
        .onAppear { receiver.start() }
        .onDisappear { receiver.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { receiver.stop(); dismiss() }
        }
    }
}

/// A truthful, single-stage restore display. `previewOnly` is for design/test
/// previews and is always labeled; production callers must pass state emitted by
/// the pairing/import coordinator rather than simulating progress.
struct TVDirectSyncRestoreProgressView: View {
    let progress: TVDirectSyncProgress
    var previewOnly = false

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if previewOnly {
                Label("Preview only — no data is being transferred", systemImage: "eye")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.yellow)
                    .accessibilityAddTraits(.isHeader)
            }

            HStack(spacing: 18) {
                statusSymbol
                    .frame(width: 42, height: 42)
                VStack(alignment: .leading, spacing: 8) {
                    Text(progress.stage.title)
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(Color.kyroOnSurface)
                        .accessibilityAddTraits(.isHeader)
                    if let countLabel = progress.countLabel {
                        Text(countLabel)
                            .font(.system(size: 21))
                            .foregroundStyle(Color.kyroOnSurface.opacity(0.65))
                    } else if progress.stage == .receiving {
                        Text("Waiting for a validated record count")
                            .font(.system(size: 21))
                            .foregroundStyle(Color.kyroOnSurface.opacity(0.65))
                    }
                }
            }

            if !progress.isValid {
                Label("Progress data is invalid", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.kyroStatusWarning)
            } else if progress.stage == .receiving {
                if let fraction = progress.fraction {
                    ProgressView(value: fraction)
                        .progressViewStyle(.linear)
                        .accessibilityLabel("Transfer progress")
                        .accessibilityValue(progress.countLabel ?? "")
                } else {
                    ProgressView()
                        .accessibilityLabel("Transfer progress; total count not yet known")
                }
            } else if progress.stage == .preparingSession || progress.stage == .waitingForPhone
                        || progress.stage == .authenticatingPeer || progress.stage == .validating
                        || progress.stage == .committing {
                ProgressView()
                    .accessibilityLabel(progress.stage.title)
            }
        }
        .padding(32)
        .frame(maxWidth: 760, alignment: .leading)
        .background(Color.kyroSurface, in: RoundedRectangle(cornerRadius: 24))
    }

    @ViewBuilder
    private var statusSymbol: some View {
        switch progress.stage {
        case .complete:
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 36)).foregroundStyle(Color.kyroStatusLive)
        case .failed:
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 36)).foregroundStyle(Color.kyroStatusWarning)
        case .cancelled:
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 36)).foregroundStyle(Color.kyroOnSurface.opacity(0.55))
        default:
            Image(systemName: "iphone.and.arrow.forward")
                .font(.system(size: 34)).foregroundStyle(Color.kyroOnSurface)
        }
    }
}
#endif
