import Foundation
import Testing

@testable import JustSessions

@MainActor
struct JumpPaletteItemsTests {
    @Test func aSessionWithATabInAnyWindowIsListedOnceAsThatTab() throws {
        let sandbox = try TwoWindowSandbox(sessionCount: 3)
        defer { sandbox.tearDown() }
        let ownTab = try #require(sandbox.openTab(of: sandbox.conversations[0], in: sandbox.first))
        let otherWindowTab = try #require(sandbox.openTab(of: sandbox.conversations[1], in: sandbox.second))

        let items = sandbox.first.jumpPaletteItems()

        #expect(items.openTabs.map(\.target) == [.tab(ownTab.id), .tab(otherWindowTab.id)])
        #expect(items.sessions.map(\.target) == [.conversation(sandbox.conversations[2].id)])
    }

    @Test func tabsAreListedLastSelectedFirstWithTheShownOneApart() throws {
        let sandbox = try TwoWindowSandbox(sessionCount: 3)
        defer { sandbox.tearDown() }
        let tabs = try sandbox.conversations.map { try #require(sandbox.openTab(of: $0, in: sandbox.first)) }
        for index in [2, 0, 1] { sandbox.first.selectTerminal(tabs[index].id) }

        let items = sandbox.first.jumpPaletteItems()

        #expect(items.tabsOnScreen.map(\.target) == [.tab(tabs[1].id)])
        #expect(items.openTabs.map(\.target) == [.tab(tabs[0].id), .tab(tabs[2].id)])
    }

    @Test func whatWaitsForYouIsListedApartInTheBellsOrder() throws {
        let sandbox = try TwoWindowSandbox(sessionCount: 3)
        defer { sandbox.tearDown() }
        let tab = try #require(sandbox.openTab(of: sandbox.conversations[0], in: sandbox.first))
        tab.updateCLIActivity(.needsInput(reason: nil))
        let detached = sandbox.conversations[1]
        sandbox.first.setTmuxSessionNames([TmuxSessionName.forConversation(detached)], on: .thisMac)
        sandbox.first.detachedCLIActivities = [detached.id: .needsInput(reason: nil)]

        let items = sandbox.first.jumpPaletteItems()

        #expect(Set(items.waitingForYou.map(\.target)) == [.tab(tab.id), .conversation(detached.id)])
        #expect(items.openTabs.isEmpty)
        #expect(items.sessions.map(\.target) == [.conversation(sandbox.conversations[2].id)])
    }

    @Test func archivedSessionsAreLeftOut() throws {
        let sandbox = try TwoWindowSandbox(sessionCount: 2)
        defer { sandbox.tearDown() }
        sandbox.first.setArchived(true, conversations: [sandbox.conversations[0]])
        #expect(sandbox.first.jumpPaletteItems().sessions.map(\.target) == [.conversation(sandbox.conversations[1].id)])
    }

    @Test func sshSessionsAreFoundByTheirHost() throws {
        let sandbox = try TwoWindowSandbox()
        defer { sandbox.tearDown() }
        let sshSession = sandbox.listSSHSession()

        let found = JumpPaletteResults(of: sandbox.first.jumpPaletteItems(), matching: "devbox").items

        #expect(found.map(\.target) == [.conversation(sshSession.id), .project(sshSession.projectDirectoryKey)])
        #expect(found.map(\.hostName) == ["devbox", "devbox"])
    }

    @Test func choosingATabOfAnotherWindowSelectsItThere() throws {
        let sandbox = try TwoWindowSandbox()
        defer { sandbox.tearDown() }
        let tab = try #require(sandbox.openTab(of: sandbox.conversation, in: sandbox.second))

        sandbox.first.showTabOfAnyWindow(tab.id)

        #expect(sandbox.second.selectedTerminalID == tab.id)
        #expect(sandbox.first.selectedTerminalID == nil)
    }
}
