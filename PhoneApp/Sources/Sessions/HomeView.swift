import SwiftUI

struct HomeView: View {
    let connection: MacConnectionModel
    let onUnpair: () -> Void
    @State private var selectedSessionID: String?
    @State private var detailMode: SessionDetailMode = .chat
    @State private var sessionSwitchEdge: Edge = .trailing
    @State private var settingsArePresented = false
    @State private var openRequests = SessionOpenRequests.shared

    var body: some View {
        NavigationSplitView {
            HomeContentView(connection: connection, selectedSessionID: $selectedSessionID, onPairAgain: onUnpair)
                .navigationTitle(connection.pairedMac.macName)
                .navigationSplitViewColumnWidth(min: 320, ideal: 380, max: 480)
                .toolbar {
                    ConnectionStatusToolbarItem(state: connection.connectionState)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            settingsArePresented = true
                        } label: {
                            Image(systemName: "gearshape")
                        }
                        .accessibilityLabel("Settings")
                    }
                }
        } detail: {
            if let selectedSessionID {
                ZStack {
                    SessionDetailView(
                        connection: connection, sessionID: selectedSessionID, mode: $detailMode,
                        onShowAllSessions: { self.selectedSessionID = nil }
                    )
                    .id(selectedSessionID)
                    .transition(.push(from: sessionSwitchEdge))
                }
                .safeAreaInset(edge: .top, spacing: 0) {
                    SessionTabBar(connection: connection, sessionID: selectedSessionID, onSwitch: switchSession(to:))
                }
            } else {
                ContentUnavailableView("Choose a session", systemImage: "text.bubble")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(ThemePalette.contentSurface)
            }
        }
        .sheet(isPresented: $settingsArePresented) {
            SettingsView(connection: connection, onUnpair: onUnpair)
        }
        .onChange(of: selectedSessionID, initial: true) { _, sessionID in
            connection.follow(sessionID: sessionID)
        }
        .onChange(of: openRequests.pendingSessionID, initial: true) { _, sessionID in
            guard let sessionID else { return }
            selectedSessionID = sessionID
            openRequests.pendingSessionID = nil
        }
        .onAppear(perform: applyLaunchOptions)
    }

    private func switchSession(to sessionID: String) {
        let switchingOrder = connection.sessionState.tabList.switchingOrder
        let currentIndex = selectedSessionID.flatMap(switchingOrder.firstIndex(of:)) ?? 0
        sessionSwitchEdge = (switchingOrder.firstIndex(of: sessionID) ?? 0) >= currentIndex ? .trailing : .leading
        withAnimation(.snappy) { selectedSessionID = sessionID }
    }

    private func applyLaunchOptions() {
        #if DEBUG
            if let sessionID = LaunchOptions.sessionToOpen, selectedSessionID == nil { selectedSessionID = sessionID }
            if LaunchOptions.opensTerminal { detailMode = .terminal }
            if LaunchOptions.showsSettings { settingsArePresented = true }
        #endif
    }
}

struct HomeContentView: View {
    let connection: MacConnectionModel
    @Binding var selectedSessionID: String?
    let onPairAgain: () -> Void

    var body: some View {
        let state = connection.sessionState
        Group {
            if connection.connectionState == .notTrusted {
                NotTrustedView(macName: connection.pairedMac.macName, onPairAgain: onPairAgain)
            } else if state.sessions.isEmpty, connection.connectionState == .connecting {
                ConnectingView(macName: connection.pairedMac.macName)
            } else if state.sessions.isEmpty, state.tabList.windows.isEmpty, connection.connectionState.isConnected,
                state.hasReceivedSessions
            {
                NoSessionsView(macName: connection.pairedMac.macName)
            } else {
                MacTabListView(connection: connection, selectedSessionID: $selectedSessionID)
            }
        }
        .refreshable { await reconnectAndWait() }
    }

    private func reconnectAndWait() async {
        connection.reconnectNow()
        for _ in 0..<30 where !connection.connectionState.isConnected {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }
}
