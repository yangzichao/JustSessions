import JustSessionsPhoneProtocol
import SwiftUI

struct SessionDetailView: View {
    let connection: MacConnectionModel
    let sessionID: String
    @Binding var mode: SessionDetailMode
    let onShowAllSessions: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        let state = connection.sessionState
        let session = state.lastKnownSession(withID: sessionID)
        let hasEnded = state.hasEnded(sessionID: sessionID)
        Group {
            switch mode {
            case .chat:
                ChatTranscriptView(
                    session: session, messages: state.transcripts[sessionID] ?? [], screenLines: state.screens[sessionID] ?? [],
                    hasEnded: hasEnded
                )
                .background(ThemePalette.contentSurface)
            case .terminal:
                SessionTerminalTab(connection: connection, sessionID: sessionID, hasEnded: hasEnded)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if !connection.connectionState.isConnected {
                SessionConnectionBanner(state: connection.connectionState)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SessionInputPanel(
                mode: mode, hasEnded: hasEnded, canType: connection.canType, isConnected: connection.connectionState.isConnected,
                onSendText: { text in connection.send(text: text, to: sessionID) },
                onSendKey: { key in connection.send(key: key, to: sessionID) })
        }
        .navigationTitle(session?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("View", selection: $mode) {
                    ForEach(SessionDetailMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 210)
            }
            if horizontalSizeClass == .compact {
                ToolbarItem(placement: .topBarTrailing) {
                    TabCountButton(count: state.tabList.switchingOrder.count, action: onShowAllSessions)
                }
            }
        }
        .toolbarBackground(ThemePalette.sidebarSurface, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .alert("This session isn't running any more.", isPresented: sessionNotFoundAlertIsPresented) {
            Button("OK", role: .cancel) {}
        }
    }

    private var sessionNotFoundAlertIsPresented: Binding<Bool> {
        Binding(get: { connection.lastRefusal == .sessionNotFound }, set: { if !$0 { connection.clearLastRefusal() } })
    }
}

struct SessionConnectionBanner: View {
    let state: MacConnectionState

    var body: some View {
        HStack(spacing: 8) {
            if state == .unreachable {
                Image(systemName: "wifi.exclamationmark")
            } else {
                ProgressView().controlSize(.mini)
            }
            Text(state == .unreachable ? "Can't reach the Mac" : "Reconnecting…")
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(state == .unreachable ? ThemePalette.warningText : ThemePalette.secondaryText)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(ThemePalette.sidebarSurface)
        .overlay(alignment: .bottom) { Rectangle().fill(ThemePalette.hairline).frame(height: 1) }
    }
}
