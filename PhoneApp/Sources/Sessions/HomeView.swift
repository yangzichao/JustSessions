import JustSessionsAppearance
import JustSessionsPhoneProtocol
import SwiftUI

struct HomeView: View {
    let connection: MacConnectionModel
    let onUnpair: () -> Void
    @State private var selectedSessionID: String?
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
                SessionDetailView(connection: connection, sessionID: selectedSessionID)
                    .id(selectedSessionID)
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

    private func applyLaunchOptions() {
        #if DEBUG
            if let sessionID = LaunchOptions.sessionToOpen, selectedSessionID == nil { selectedSessionID = sessionID }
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
            } else if state.sessions.isEmpty, connection.connectionState.isConnected, state.hasReceivedSessions {
                NoSessionsView(macName: connection.pairedMac.macName)
            } else {
                sessionList(state)
            }
        }
        .refreshable { await reconnectAndWait() }
    }

    private func sessionList(_ state: MacSessionState) -> some View {
        List(selection: $selectedSessionID) {
            if connection.connectionState == .unreachable {
                Section {
                    UnreachableCard(macName: connection.pairedMac.macName, onRetry: connection.reconnectNow)
                        .listRowBackground(ThemePalette.raisedSurface.color)
                }
            }
            if !state.waitingSessions.isEmpty {
                Section {
                    ForEach(state.waitingSessions) { session in
                        sessionRow(session)
                    }
                } header: {
                    Text("Waiting for you")
                        .foregroundStyle(ThemePalette.secondaryText)
                }
            }
            if !state.runningSessions.isEmpty {
                Section {
                    ForEach(state.runningSessions) { session in
                        sessionRow(session)
                    }
                } header: {
                    Text("Running")
                        .foregroundStyle(ThemePalette.secondaryText)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(ThemePalette.sidebarSurface)
        .opacity(connection.connectionState.isConnected || state.sessions.isEmpty ? 1 : 0.92)
        .animation(.default, value: state.sessions)
    }

    private func sessionRow(_ session: PhoneSessionSummary) -> some View {
        NavigationLink(value: session.id) { SessionRowView(session: session) }
            .listRowBackground(
                selectedSessionID == session.id
                    ? ThemeColor(role: .selectedRow(ProviderBrand(rawValue: session.toolName))).color
                    : ThemePalette.raisedSurface.color)
    }

    private func reconnectAndWait() async {
        connection.reconnectNow()
        for _ in 0..<30 where !connection.connectionState.isConnected {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }
}
