import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

struct MacTabListTests {
    private func summary(_ id: String, status: PhoneSessionStatus = .idle) -> PhoneSessionSummary {
        PhoneSessionSummary(
            id: id, toolName: "Claude Code", title: id, projectName: "app", status: status,
            wait: status == .waiting ? PhoneSessionWait(reason: "Permission", since: Date(timeIntervalSince1970: 0)) : nil)
    }

    private func tab(_ id: String, sessionID: String?, toolName: String? = "Claude Code", status: PhoneTabStatus = .idle) -> PhoneTab {
        PhoneTab(id: id, title: id, toolName: toolName, sessionID: sessionID, status: status)
    }

    private func group(_ id: String, sshDestination: String? = nil, tabs: [PhoneTab]) -> PhoneTabGroup {
        PhoneTabGroup(id: id, projectName: id, sshDestination: sshDestination, colorIndex: 0, tabs: tabs)
    }

    private var layout: PhoneTabLayout {
        PhoneTabLayout(windows: [
            PhoneTabWindow(
                groups: [
                    group("app", tabs: [tab("a1", sessionID: "s1"), tab("shell", sessionID: nil, toolName: nil)]),
                    group("api", sshDestination: "devbox", tabs: [tab("remote", sessionID: nil)]),
                ], selectedTabID: "a1"),
            PhoneTabWindow(groups: [group("app", tabs: [tab("a2", sessionID: "s2", status: .waiting)])], selectedTabID: "a2"),
        ])
    }

    @Test func switchingFollowsTheMacsTabsAcrossWindowsThenSessionsOutsideTabs() {
        let list = MacTabList(sessions: [summary("s2", status: .waiting), summary("detached"), summary("s1")], layout: layout)
        #expect(list.switchingOrder == ["s1", "s2", "detached"])
        #expect(list.sessionsOutsideTabs.map(\.id) == ["detached"])
        #expect(list.waitingSessions.map(\.id) == ["s2"])
        #expect(list.showsWindowTitles)
        #expect(list.sessionID(after: "s1") == "s2")
        #expect(list.sessionID(before: "s1") == nil)
        #expect(list.sessionID(after: "detached") == nil)
        #expect(list.position(of: "s2") == 2)
    }

    @Test func aTabWhoseSessionIsNotListedIsNotSwitchedTo() {
        let list = MacTabList(sessions: [summary("s2")], layout: layout)
        #expect(list.switchingOrder == ["s2"])
    }

    @Test func withoutTabsSwitchingFollowsTheSessionList() {
        let list = MacTabList(sessions: [summary("s2", status: .waiting), summary("s1")], layout: nil)
        #expect(!list.mirrorsMacTabs)
        #expect(list.switchingOrder == ["s2", "s1"])
        #expect(!list.showsWindowTitles)
    }

    @Test func tabsThePhoneCannotOpenSayWhy() {
        let listed: Set<String> = ["s1"]
        let local = group("app", tabs: [])
        let remote = group("api", sshDestination: "devbox", tabs: [])
        #expect(MacTabAvailability(tab: tab("a", sessionID: "s1"), group: local, listedSessionIDs: listed) == .openable(sessionID: "s1"))
        #expect(MacTabAvailability(tab: tab("b", sessionID: nil), group: remote, listedSessionIDs: listed) == .onSSHHost("devbox"))
        #expect(
            MacTabAvailability(tab: tab("c", sessionID: nil, toolName: nil), group: local, listedSessionIDs: listed) == .plainTerminal)
        #expect(
            MacTabAvailability(tab: tab("d", sessionID: nil, status: .notStarted), group: local, listedSessionIDs: listed) == .notStarted)
        #expect(MacTabAvailability(tab: tab("e", sessionID: nil, status: .ended), group: local, listedSessionIDs: listed) == .ended)
        #expect(MacTabAvailability(tab: tab("f", sessionID: "gone"), group: local, listedSessionIDs: listed) == .notOpenable)
    }

    @Test func aCollapsedGroupShowsItsMostPressingStatus() {
        #expect(PhoneTabStatus.mostPressing(of: [.idle, .working, .finishedUnseen]) == .finishedUnseen)
        #expect(PhoneTabStatus.mostPressing(of: [.idle, .waiting]) == .waiting)
        #expect(PhoneTabStatus.mostPressing(of: [.ended, .notStarted]) == nil)
    }
}
