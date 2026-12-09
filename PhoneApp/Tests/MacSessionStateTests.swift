import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

struct MacSessionStateTests {
    private let waitingSession = PhoneSessionSummary(
        id: "claude/1", toolName: "Claude Code", title: "Refactor the tab model", projectName: "JustSessions", status: .waiting,
        wait: PhoneSessionWait(reason: "Permission", since: Date(timeIntervalSince1970: 1_000)))
    private let workingSession = PhoneSessionSummary(
        id: "codex/2", toolName: "Codex", title: "Add retries", projectName: "Worker", status: .working, wait: nil)

    @Test func sessionsFromAMacWithoutTabsSplitIntoWaitingAndRunningInMacOrder() {
        var state = MacSessionState()
        _ = state.apply(.sessions([workingSession, waitingSession], tabs: nil))
        #expect(!state.tabList.mirrorsMacTabs)
        #expect(state.tabList.waitingSessions.map(\.id) == ["claude/1"])
        #expect(state.tabList.sessionsOutsideTabs.map(\.id) == ["codex/2"])
    }

    @Test func sessionsKeepTheTabsTheMacSent() {
        var state = MacSessionState()
        let tab = PhoneTab(id: "tab", title: "Add retries", toolName: "Codex", sessionID: "codex/2", status: .working)
        let layout = PhoneTabLayout(windows: [
            PhoneTabWindow(
                groups: [PhoneTabGroup(id: "/w", projectName: "Worker", sshDestination: nil, colorIndex: 2, tabs: [tab])],
                selectedTabID: "tab")
        ])
        _ = state.apply(.sessions([workingSession], tabs: layout))
        #expect(state.tabLayout == layout)
        #expect(state.tabList.mirrorsMacTabs)
    }

    @Test func welcomeSetsTypingPermission() {
        var state = MacSessionState()
        let signal = state.apply(.welcome(PhoneWelcome(macName: "Studio", canType: false, endpoints: [])))
        #expect(signal == .welcomed(PhoneWelcome(macName: "Studio", canType: false, endpoints: [])))
        #expect(!state.canType)
    }

    @Test func viewOnlyRefusalTurnsTypingOff() {
        var state = MacSessionState()
        #expect(state.apply(.refused(.viewOnly)) == .refused(.viewOnly))
        #expect(!state.canType)
    }

    @Test func notTrustedRefusalIsSignalled() {
        var state = MacSessionState()
        #expect(state.apply(.refused(.notTrusted)) == .notTrusted)
    }

    @Test func transcriptAndScreenAreStoredPerSession() {
        var state = MacSessionState()
        _ = state.apply(.transcript(sessionID: "claude/1", messages: [PhoneTranscriptMessage(role: .user, text: "Push it")]))
        _ = state.apply(.screen(sessionID: "claude/1", lines: ["❯ 1. Yes"]))
        #expect(state.transcripts["claude/1"] == [PhoneTranscriptMessage(role: .user, text: "Push it")])
        #expect(state.screens["claude/1"] == ["❯ 1. Yes"])
    }

    @Test func sessionMissingFromTheListHasEndedButKeepsItsSummary() {
        var state = MacSessionState()
        _ = state.apply(.sessions([waitingSession], tabs: nil))
        _ = state.apply(.sessions([], tabs: nil))
        #expect(state.hasEnded(sessionID: "claude/1"))
        #expect(state.lastKnownSession(withID: "claude/1") == waitingSession)
    }

    @Test func disconnectingDoesNotEndSessions() {
        var state = MacSessionState()
        _ = state.apply(.sessions([], tabs: nil))
        state.markDisconnected()
        #expect(!state.hasEnded(sessionID: "claude/1"))
    }
}
