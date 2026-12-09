import SwiftUI

struct PairingInstructionsView: View {
    let onScan: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                PairingHeroIcon(systemName: ThisDevice.withMacSymbolName)
                    .padding(.top, 36)
                VStack(spacing: 10) {
                    Text("Pair with your Mac")
                        .font(.largeTitle.weight(.bold))
                    Text("Answer your Mac's CLIs from your \(ThisDevice.model), over Wi-Fi, Tailscale, or your own VPN.")
                        .font(.body)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .multilineTextAlignment(.center)
                }
                VStack(alignment: .leading, spacing: 18) {
                    PairingInstructionStep(number: 1, text: "Open JustSessions on your Mac.")
                    PairingInstructionStep(number: 2, text: "Go to Settings → Phone access and turn it on.")
                    PairingInstructionStep(number: 3, text: "Click Pair a phone, then scan the code it shows.")
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ThemePalette.raisedSurface, in: RoundedRectangle(.panel))
                .overlay(RoundedRectangle(.panel).stroke(ThemePalette.hairline, lineWidth: 1))
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background(ThemePalette.sidebarSurface)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button(action: onScan) {
                    Label("Scan Pairing Code", systemImage: "qrcode.viewfinder")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(ThemeProminentButtonStyle())
                .controlSize(.large)
                Text("No account needed. Your sessions travel only between your Mac and this \(ThisDevice.model).")
                    .font(.footnote)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .background(ThemePalette.sidebarSurface)
        }
    }
}

struct PairingInstructionStep: View {
    let number: Int
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text(number, format: .number)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(ThemePalette.inkForeground)
                .frame(width: 26, height: 26)
                .background(ThemePalette.ink, in: .circle)
            Text(text)
                .font(.body)
                .foregroundStyle(ThemePalette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct PairingHeroIcon: View {
    let systemName: String
    var tint = ThemePalette.ink

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 46, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: 112, height: 112)
            .background(tint.opacity(0.12), in: .circle)
            .accessibilityHidden(true)
    }
}
