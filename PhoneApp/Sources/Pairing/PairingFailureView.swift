import SwiftUI

struct PairingFailureView: View {
    let failure: PairingFailure
    let onTryAgain: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            PairingHeroIcon(systemName: symbolName, tint: ThemePalette.warning)
            VStack(spacing: 10) {
                Text(title)
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                Text(message)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            VStack(spacing: 10) {
                Button(action: onTryAgain) {
                    Label("Scan Again", systemImage: "qrcode.viewfinder")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(ThemeProminentButtonStyle())
                Button("Back", action: onDismiss)
                    .buttonStyle(.borderless)
            }
            .controlSize(.large)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemePalette.sidebarSurface)
    }

    private var symbolName: String {
        switch failure {
        case .declined: "hand.raised.fill"
        case .unreachable, .connectionLost: "wifi.exclamationmark"
        case .timedOut: "clock.badge.exclamationmark"
        case .unreadableCode: "qrcode"
        case .couldNotSave: "exclamationmark.triangle.fill"
        }
    }

    private var title: LocalizedStringKey {
        switch failure {
        case .declined(let macName): "\(macName) declined"
        case .unreachable(let macName): "Can't reach \(macName)"
        case .timedOut(let macName): "\(macName) didn't answer"
        case .connectionLost(let macName): "Lost the connection to \(macName)"
        case .unreadableCode: "That isn't a JustSessions code"
        case .couldNotSave: "Couldn't save the pairing"
        }
    }

    private var message: LocalizedStringKey {
        switch failure {
        case .declined: "The Mac said no. Show a new code on the Mac and scan it again."
        case .unreachable:
            "Make sure this \(ThisDevice.model) is on the same Wi-Fi as the Mac, or that Tailscale or your VPN is on, and that JustSessions may use the local network."
        case .timedOut: "Nobody clicked Allow on the Mac within two minutes. Show a new code and try again."
        case .connectionLost: "The pairing code may have expired. Show a new code on the Mac and scan it again."
        case .unreadableCode: "Scan the code from Settings → Phone access → Pair a phone on your Mac."
        case .couldNotSave: "This \(ThisDevice.model) couldn't store the pairing in its keychain. Try again."
        }
    }
}
