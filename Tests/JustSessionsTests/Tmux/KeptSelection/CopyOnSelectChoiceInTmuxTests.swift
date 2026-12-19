import Foundation
import Testing

@testable import JustSessions

@MainActor
struct CopyOnSelectChoiceInTmuxTests {
    @Test func theChoiceReachesEachHostWithARunningTabOnce() async throws {
        let fixture = try StoreFixture()
        defer { fixture.tearDown() }
        let recorder = RemoteCommandRecorder()
        for (host, tmuxSessionName) in [("devbox", "one"), ("devbox", "two"), ("buildbox", "three"), ("directbox", nil)] {
            fixture.openRunningTab(on: host, tmuxSessionName: tmuxSessionName.map { "justsessions-pi-\($0)" })
        }

        fixture.store.setTmuxKeepsSelection(true, remoteRunner: recorder.runner(answering: (0, "")))

        try await expectEventually { recorder.commands.count == 2 }
        #expect(Set(recorder.commands.map(\.host)) == ["devbox", "buildbox"])
        for (host, command) in recorder.commands {
            #expect(command == RemoteTmuxCommands.setKeepsSelectionCommand(true, on: host))
        }
    }

    @Test func aReopenedTabWaitingToBeShownFollowsTheChoice() async throws {
        let fixture = try StoreFixture()
        defer { fixture.tearDown() }
        let conversation = Conversation.fixture(provider: .pi, projectPath: "/srv/app", host: .ssh("devbox"))
        fixture.store.replaceConversations(on: .ssh("devbox"), with: [conversation])
        let waitingTab = try #require(
            try fixture.store.makeTerminal(for: conversation, action: .resume, startsOnceShown: true, engine: .swiftTerm))
        fixture.store.insertReopenedTerminal(waitingTab, at: 0, selecting: false)
        #expect(waitingTab.command.arguments.last?.contains("\(TmuxKeptSelection.option) 0") == true)

        fixture.copyOnSelectStore.setCopiesOnSelect(false)

        try await expectEventually { fixture.store.terminalSessions.first?.id != waitingTab.id }
        let remadeTab = try #require(fixture.store.terminalSessions.first)
        #expect(remadeTab.isWaitingToBeShown)
        #expect(remadeTab.command.arguments.last?.contains("\(TmuxKeptSelection.option) 1") == true)
    }

    @Test func copyingTheWaitingTextBringsTheTabsSessionBackToTheBottom() async throws {
        let fixture = try StoreFixture()
        defer { fixture.tearDown() }
        let recorder = RemoteCommandRecorder()
        let tab = fixture.openRunningTab(on: "devbox", tmuxSessionName: "justsessions-pi-one")
        fixture.store.returnToTheBottomOnceKeptSelectionIsCopied(in: tab, remoteRunner: recorder.runner(answering: (0, "")))
        let clipboard = try CopyOnSelectFixture(copiesOnSelect: false)
        defer { clipboard.tearDown() }
        clipboard.use(in: tab.terminalView.selectionClipboard)
        tab.terminalView.selectionClipboard.mouseDragged()
        #expect(tab.terminalView.selectionClipboard.keepsFromPasteboard("alpha"))

        tab.terminalView.copy(tab.terminalView)

        try await expectEventually { !recorder.commands.isEmpty }
        #expect(recorder.commands.map(\.command) == [RemoteTmuxCommands.returnToTheBottomCommand("justsessions-pi-one", on: "devbox")])
    }

    @MainActor
    private struct StoreFixture {
        let copyOnSelectStore: TerminalCopyOnSelectStore
        let store: ConversationStore
        private let settings: IsolatedUserDefaults

        init() throws {
            settings = try IsolatedUserDefaults()
            RemoteHostList(hosts: ["devbox", "buildbox", "directbox"]).save(to: settings.userDefaults)
            copyOnSelectStore = TerminalCopyOnSelectStore(userDefaults: settings.userDefaults)
            store = ConversationStore(
                adapters: [PiAdapter(sessionsDirectory: URL(fileURLWithPath: "/unused"))],
                userDefaults: settings.userDefaults,
                terminalCopyOnSelectStore: copyOnSelectStore,
                startsBackgroundPolling: false
            )
        }

        @discardableResult
        func openRunningTab(on host: String, tmuxSessionName: String?) -> TerminalSession {
            let tab = TerminalSession(
                engine: .swiftTerm,
                conversation: nil,
                provider: .pi,
                projectPath: "/srv/app",
                action: .new,
                displayTitle: "New session",
                command: NativeCLICommand(executablePath: "/bin/sleep", arguments: ["600"], workingDirectory: "/", environment: []),
                host: .ssh(host),
                tmuxSessionName: tmuxSessionName
            )
            store.openTerminal(tab)
            return tab
        }

        func tearDown() {
            store.closeAllTerminals()
            settings.removeSuite()
        }
    }
}
