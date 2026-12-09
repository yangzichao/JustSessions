import SwiftUI

struct PairingProgressView: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            PairingHeroIcon(systemName: ThisDevice.besideMacSymbolName)
            ProgressView()
                .controlSize(.large)
            VStack(spacing: 8) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(.body)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            Button("Cancel", role: .cancel, action: onCancel)
                .buttonStyle(QuietBorderedButtonStyle())
                .controlSize(.large)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemePalette.sidebarSurface)
    }
}

struct PairingSuccessView: View {
    let macName: String

    var body: some View {
        VStack(spacing: 20) {
            PairingHeroIcon(systemName: "checkmark", tint: ThemePalette.live)
                .symbolEffect(.bounce, value: macName)
            Text("Paired with \(macName)")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemePalette.sidebarSurface)
    }
}

struct PairingConfirmationView: View {
    let macName: String
    let onPair: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            PairingHeroIcon(systemName: "link")
            VStack(spacing: 10) {
                Text("Pair with \(macName)?")
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                Text("Continue only if you just opened this pairing link from your own Mac.")
                    .foregroundStyle(ThemePalette.secondaryText)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            VStack(spacing: 10) {
                Button(action: onPair) {
                    Text("Pair").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(ThemeProminentButtonStyle())
                Button("Cancel", role: .cancel, action: onCancel)
                    .buttonStyle(.borderless)
            }
            .controlSize(.large)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemePalette.sidebarSurface)
    }
}
