import JustSessionsPhoneProtocol
import SwiftUI

struct HomeView: View {
    let connection: MacConnectionModel
    let onUnpair: () -> Void
    @State private var navigationPath: [String] = []
    @State private var settingsArePresented = false
    @State private var openRequests = SessionOpenRequests.shared

    var body: some View {
        NavigationStack(path: $navigationPath) {
            HomeContentView(connection: connection, onPairAgain: onUnpair)
                .navigationTitle(connection.pairedMac.macName)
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
                .navigationDestination(for: String.self) { sessionID in
                    SessionDetailView(connection: connection, sessionID: sessionID)
                }
        }
        .sheet(isPresented: $settingsArePresented) {
            SettingsView(connection: connection, onUnpair: onUnpair)
        }
        .onChange(of: openRequests.pendingSessionID, initial: true) { _, sessionID in
            guard let sessionID else { return }
            navigationPath = [sessionID]
            openRequests.pendingSessionID = nil
        }
        .onAppear(perform: applyLaunchOptions)
    }

    private func applyLaunchOptions() {
        #if DEBUG
            if let sessionID = LaunchOptions.sessionToOpen, navigationPath.isEmpty { navigationPath = [sessionID] }
            if LaunchOptions.showsSettings { settingsArePresented = true }
        #endif
    }
}

struct HomeContentView: View {
    let connection: MacConnectionModel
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
        List {
            if connection.connectionState == .unreachable {
                Section {
                    UnreachableCard(macName: connection.pairedMac.macName, onRetry: connection.reconnectNow)
                }
            }
            if !state.waitingSessions.isEmpty {
                Section {
                    ForEach(state.waitingSessions) { session in
                        NavigationLink(value: session.id) { SessionRowView(session: session) }
                    }
                } header: {
                    Text("Waiting for you")
                }
            }
            if !state.runningSessions.isEmpty {
                Section {
                    ForEach(state.runningSessions) { session in
                        NavigationLink(value: session.id) { SessionRowView(session: session) }
                    }
                } header: {
                    Text("Running")
                }
            }
        }
        .listStyle(.insetGrouped)
        .opacity(connection.connectionState.isConnected || state.sessions.isEmpty ? 1 : 0.92)
        .animation(.default, value: state.sessions)
    }

    private func reconnectAndWait() async {
        connection.reconnectNow()
        for _ in 0..<30 where !connection.connectionState.isConnected {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }
}
