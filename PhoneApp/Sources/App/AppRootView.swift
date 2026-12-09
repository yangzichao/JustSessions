import SwiftUI

struct AppRootView: View {
    let appModel: PhoneAppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if let connection = appModel.connection {
                HomeView(connection: connection, onUnpair: appModel.unpair)
            } else {
                PairingFlowView(model: appModel.pairing)
            }
        }
        .overlay {
            if appModel.appLock.isLocked {
                LockScreenView(appLock: appModel.appLock)
                    .transition(.opacity)
            }
        }
        .animation(.default, value: appModel.appLock.isLocked)
        .tint(ThemePalette.ink)
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                appModel.connection?.start()
                if appModel.appLock.isLocked { Task { await appModel.appLock.unlock() } }
            case .background:
                appModel.connection?.stop()
            default:
                break
            }
        }
        .onOpenURL { url in appModel.handleOpenedURL(url) }
        .alert(
            "Pair with a different Mac?", isPresented: replacementAlertIsPresented, presenting: appModel.replacementPairingLink
        ) { link in
            Button("Pair with \(link.macName)") { appModel.replacePairing(with: link) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text(
                "This \(ThisDevice.model) works with one Mac at a time. Pairing with a new Mac unpairs \(appModel.connection?.pairedMac.macName ?? "")."
            )
        }
    }

    private var replacementAlertIsPresented: Binding<Bool> {
        Binding(get: { appModel.replacementPairingLink != nil }, set: { if !$0 { appModel.replacementPairingLink = nil } })
    }
}
