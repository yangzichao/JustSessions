import Network
import SwiftUI

struct SessionTerminalTab: View {
    let connection: MacConnectionModel
    let sessionID: String
    let hasEnded: Bool
    @State private var status: TerminalAttachStatus = .attaching
    @State private var attachAttempt = 0

    var body: some View {
        ZStack {
            Color(uiColor: ZoomableTerminalView.backgroundColor)
            if let candidate = connection.connectedCandidate, !hasEnded {
                RemoteTerminalView(
                    endpoint: candidate.endpoint, macPublicKey: connection.pairedMac.macPublicKey, hello: connection.makeHello(),
                    sessionID: sessionID, allowsTyping: connection.canType, onStatusChange: { status = $0 }
                )
                .id(TerminalAttachIdentity(endpoint: candidate.endpoint, attempt: attachAttempt))
            }
            statusOverlay
        }
        .environment(\.colorScheme, .dark)
        .onChange(of: connection.connectedCandidate) { status = .attaching }
    }

    @ViewBuilder
    private var statusOverlay: some View {
        if hasEnded {
            TerminalStatusMessage(systemImage: "stop.circle", text: "This session has ended.")
        } else if connection.connectedCandidate == nil {
            TerminalStatusMessage(systemImage: "wifi.exclamationmark", text: "Waiting for the connection to the Mac…")
        } else {
            switch status {
            case .attaching:
                ProgressView("Attaching…")
                    .tint(.white)
                    .foregroundStyle(.secondary)
            case .attached:
                EmptyView()
            case .unavailable(let refusal):
                TerminalStatusMessage(
                    systemImage: "exclamationmark.triangle",
                    text: refusal == .sessionNotFound ? "This session isn't running any more." : "The Mac couldn't open this terminal.",
                    actionTitle: "Try Again", action: retry)
            case .disconnected:
                TerminalStatusMessage(
                    systemImage: "bolt.horizontal.circle", text: "The terminal disconnected.", actionTitle: "Reconnect", action: retry)
            }
        }
    }

    private func retry() {
        status = .attaching
        attachAttempt += 1
    }
}

struct TerminalAttachIdentity: Hashable {
    let endpoint: NWEndpoint
    let attempt: Int
}

struct TerminalStatusMessage: View {
    let systemImage: String
    let text: LocalizedStringKey
    var actionTitle: LocalizedStringKey?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.title)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.bordered)
            }
        }
        .padding(24)
    }
}
