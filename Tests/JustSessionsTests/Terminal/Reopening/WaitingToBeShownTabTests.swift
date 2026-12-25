import Foundation
import Testing

@testable import JustSessions

@MainActor
struct WaitingToBeShownTabTests {
    @Test func runsNothingAndCountsAsNotRunningUntilSelected() throws {
        let sandbox = try TabReopeningSandbox()
        defer { sandbox.tearDown() }
        let store = sandbox.makeStore()
        defer { store.closeAllTerminals() }
        let conversation = sandbox.conversation()
        store.replaceConversations(on: .thisMac, with: [conversation])

        let tab = try #require(try store.makeTerminal(for: conversation, action: .resume, startsOnceShown: true))
        store.insertReopenedTerminal(tab, at: 0, selecting: false)
        tab.startIfNeeded()

        #expect(tab.isWaitingToBeShown)
        #expect(tab.processID == 0)
        #expect(!tab.isRunning)
        #expect(tab.runStatus == .waitingToBeShown)
        #expect(tab.cliActivity == nil)
        #expect(store.activitySummary(forProjectDirectoryKey: conversation.projectDirectoryKey).runningCount == 0)
        #expect(store.runningTerminal(for: conversation)?.id == tab.id)
    }

    @Test func selectingItStartsIt() throws {
        let sandbox = try TabReopeningSandbox()
        defer { sandbox.tearDown() }
        let store = sandbox.makeStore()
        defer { store.closeAllTerminals() }
        let conversation = sandbox.conversation()
        store.replaceConversations(on: .thisMac, with: [conversation])
        let tab = try #require(try store.makeTerminal(for: conversation, action: .resume, startsOnceShown: true))
        store.insertReopenedTerminal(tab, at: 0, selecting: false)

        #expect(store.showRunningCLI(for: conversation))

        #expect(store.selectedTerminalID == tab.id)
        #expect(!tab.isWaitingToBeShown)
        #expect(tab.isRunning)
        #expect(tab.processID > 0)
        #expect(tab.runStatus == .running(nil))
    }

    @Test func asksTmuxForItsCLIOnlyOnceSelected() async throws {
        let sandbox = try TabReopeningSandbox()
        defer { sandbox.tearDown() }
        let conversation = sandbox.conversation()
        let listingLog = sandbox.root.appendingPathComponent("listings")
        try writeExecutableScript(
            """
            #!/bin/sh
            case "$*" in
            -V) echo "tmux 3.6a" ;;
            *list-panes*)
                echo listed >> '\(listingLog.path)'
                echo "\(TmuxSessionName.forConversation(conversation)) 4242 0" ;;
            *) exec sleep 30 ;;
            esac

            """, to: sandbox.binaryDirectory.appendingPathComponent("tmux"))
        let store = sandbox.makeStore()
        defer { store.closeAllTerminals() }
        try #require(store.commandResolver.refreshThisMacTmuxServer() != nil)
        store.replaceConversations(on: .thisMac, with: [conversation])
        let tab = try #require(try store.makeTerminal(for: conversation, action: .resume, startsOnceShown: true))
        store.insertReopenedTerminal(tab, at: 0, selecting: false)

        await store.lookUpTmuxPaneProcesses()
        #expect(!FileManager.default.fileExists(atPath: listingLog.path))

        #expect(store.showRunningCLI(for: conversation))
        await store.lookUpTmuxPaneProcesses()
        #expect(FileManager.default.fileExists(atPath: listingLog.path))
        #expect(tab.tmuxPaneProcessID == 4242)
    }

    @Test func closingItLeavesNoTmuxSessionBehind() throws {
        let sandbox = try TabReopeningSandbox()
        defer { sandbox.tearDown() }
        let store = sandbox.makeStore()
        defer { store.closeAllTerminals() }
        let conversation = sandbox.conversation()
        let tmuxSessionName = TmuxSessionName.forConversation(conversation)
        let tab = TerminalSession(
            engine: .swiftTerm,
            conversation: conversation,
            provider: .claude,
            projectPath: conversation.projectPath,
            action: .resume,
            displayTitle: "Session",
            command: NativeCLICommand(executablePath: "/bin/sh", arguments: [], workingDirectory: sandbox.project.path, environment: []),
            tmuxSessionName: tmuxSessionName,
            startsOnceShown: true
        )
        store.insertReopenedTerminal(tab, at: 0, selecting: false)

        #expect(!tab.canKeepCLIRunningAfterClose)
        store.closeTerminal(tab.id, endingTmuxSession: false)

        #expect(store.terminalSessions.isEmpty)
        #expect(store.tmuxSessionNamesByHost[.thisMac]?.contains(tmuxSessionName) != true)
    }
}
