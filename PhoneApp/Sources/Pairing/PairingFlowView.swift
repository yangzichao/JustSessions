import SwiftUI

struct PairingFlowView: View {
    let model: PairingFlowModel

    var body: some View {
        NavigationStack {
            Group {
                switch model.step {
                case .instructions, .scanning:
                    PairingInstructionsView(onScan: model.showScanner)
                case .confirming(let link):
                    PairingConfirmationView(macName: link.macName, onPair: { model.pair(using: link) }, onCancel: model.showInstructions)
                case .connecting(let macName):
                    PairingProgressView(
                        title: "Connecting to \(macName)…", message: "Looking for your Mac on this network, Tailscale, or your VPN.",
                        onCancel: model.showInstructions)
                case .waitingForApproval(let macName):
                    PairingProgressView(
                        title: "Waiting for \(macName) to allow this \(ThisDevice.model)…",
                        message: "Click Allow on your Mac to finish pairing.",
                        onCancel: model.showInstructions)
                case .paired(let macName):
                    PairingSuccessView(macName: macName)
                case .failed(let failure):
                    PairingFailureView(failure: failure, onTryAgain: model.showScanner, onDismiss: model.showInstructions)
                }
            }
            .animation(.snappy, value: model.step)
        }
        .fullScreenCover(isPresented: scannerIsPresented) {
            PairingScannerSheet(onScanned: model.handleScannedText, onCancel: model.showInstructions)
        }
    }

    private var scannerIsPresented: Binding<Bool> {
        Binding(get: { model.step == .scanning }, set: { if !$0, model.step == .scanning { model.showInstructions() } })
    }
}
