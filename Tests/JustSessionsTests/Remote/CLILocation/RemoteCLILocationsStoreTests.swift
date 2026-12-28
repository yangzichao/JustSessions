import Foundation
import Testing

@testable import JustSessions

@MainActor
struct RemoteCLILocationsStoreTests {
    private let host = "cli-locations-\(UUID().uuidString.lowercased())"
    private let installedPi = RemoteCLILocation.installed(path: "/home/me/.local/bin/pi")

    @Test func aTabWaitingToBeShownIsRemadeOnceTheHostSaysWhereItsCLIIs() throws {
        let settings = try IsolatedUserDefaults()
        defer { cleanUp(settings) }
        let store = makeStore(settings)
        defer { store.closeAllTerminals() }
        let waitingTab = try insertWaitingTab(in: store)
        #expect(!startsInstalledPi(waitingTab))

        store.applyRemoteCLILocations([.pi: installedPi], on: host)

        let remadeTab = try #require(store.terminalSessions.first)
        #expect(store.terminalSessions.count == 1)
        #expect(remadeTab.isWaitingToBeShown)
        #expect(startsInstalledPi(remadeTab))
        #expect(store.installedProvidersByHost[.ssh(host)] == [.pi])

        store.applyRemoteCLILocations([.pi: installedPi, .codex: .loginShell], on: host)
        #expect(store.terminalSessions.first?.id == remadeTab.id)
    }

    @Test func theNextLaunchStartsTheCLIFromThereBeforeItsFirstRefresh() throws {
        let settings = try IsolatedUserDefaults()
        defer { cleanUp(settings) }
        makeStore(settings).applyRemoteCLILocations([.pi: installedPi, .codex: .loginShell], on: host)
        RemoteHostCLILocations.shared.forgetLocations(on: host)

        let store = makeStore(settings)
        defer { store.closeAllTerminals() }

        #expect(startsInstalledPi(try insertWaitingTab(in: store)))
        #expect(RemoteHostCLILocations.shared.location(of: .codex, on: host) == .loginShell)
    }

    @Test func aCLITheLoginShellFindsAgainAndARemovedHostAreForgotten() throws {
        let settings = try IsolatedUserDefaults()
        defer { cleanUp(settings) }
        let cacheRoot = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: cacheRoot) }
        let store = makeStore(settings)

        store.applyRemoteCLILocations([.pi: installedPi], on: host)
        store.applyRemoteCLILocations([.pi: .loginShell], on: host)
        #expect(RemoteHostInstalledCLIPaths.load(from: settings.userDefaults).locations(on: host).isEmpty)

        store.applyRemoteCLILocations([.pi: installedPi], on: host)
        store.removeRemoteHost(host, mirror: RemoteSessionMirror(cacheRoot: cacheRoot))
        #expect(RemoteHostInstalledCLIPaths.load(from: settings.userDefaults).locations(on: host).isEmpty)
        #expect(RemoteHostCLILocations.shared.location(of: .pi, on: host) == .loginShell)
    }

    private func makeStore(_ settings: IsolatedUserDefaults) -> ConversationStore {
        RemoteHostList(hosts: [host]).save(to: settings.userDefaults)
        return ConversationStore(
            adapters: [PiAdapter(sessionsDirectory: URL(fileURLWithPath: "/unused"))],
            userDefaults: settings.userDefaults,
            startsBackgroundPolling: false
        )
    }

    private func insertWaitingTab(in store: ConversationStore) throws -> TerminalSession {
        let conversation = Conversation.fixture(provider: .pi, projectPath: "/srv/app", host: .ssh(host))
        store.replaceConversations(on: .ssh(host), with: [conversation])
        let tab = try #require(
            try store.makeTerminal(
                for: conversation, action: .resume, startsOnceShown: true, engine: store.terminalEngineStore.engine))
        store.insertReopenedTerminal(tab, at: 0, selecting: false)
        return tab
    }

    private func startsInstalledPi(_ tab: TerminalSession) -> Bool {
        tab.command.arguments.last?.contains("/home/me/.local/bin/pi") == true
    }

    private func cleanUp(_ settings: IsolatedUserDefaults) {
        settings.removeSuite()
        RemoteHostCLILocations.shared.forgetLocations(on: host)
    }
}
