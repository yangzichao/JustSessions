import Foundation
import JustSessionsAppearance
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

struct PhoneTabLayoutCatalogTests {
    private let appProject = "/Users/me/app"
    private let apiProject = "ssh://devbox/srv/api"

    private func tab(
        _ title: String, project: String, provider: ConversationProvider? = .claude, tmuxName: String? = nil,
        status: SessionRunStatus = .running(.idle)
    ) -> PhoneTabSource {
        PhoneTabSource(
            id: UUID(), title: title, provider: provider, projectDirectoryKey: project, tmuxSessionName: tmuxName, runStatus: status)
    }

    private func window(_ tabs: [PhoneTabSource], selectedTabID: UUID? = nil, openable: Set<String> = []) -> PhoneTabWindow {
        PhoneTabLayoutCatalog.window(
            tabs: tabs, selectedTabID: selectedTabID, openableSessionIDs: openable,
            projectDisplayName: { URL(fileURLWithPath: $0).lastPathComponent })
    }

    @Test func groupsFollowTheFirstTabOfEachProjectWithTheTabBarsColors() {
        let first = tab("Refactor", project: appProject)
        let second = tab("Deploy", project: apiProject)
        let third = tab("Tests", project: appProject)
        let result = window([first, second, third], selectedTabID: third.id)

        #expect(result.groups.map(\.projectName) == ["app", "api"])
        #expect(result.groups.map { $0.tabs.map(\.title) } == [["Refactor", "Tests"], ["Deploy"]])
        let expectedColors = TabGroupColorAssignment.colorIndices(
            forProjectKeys: [appProject, apiProject], paletteSize: TabGroupHexColors.count)
        #expect(result.groups.map(\.colorIndex) == expectedColors)
        #expect(result.groups.map(\.sshDestination) == [nil, "devbox"])
        #expect(result.selectedTabID == third.id.uuidString)
    }

    @Test func onlyTabsThePhoneCanOpenCarryASessionID() {
        let running = tab("Running", project: appProject, tmuxName: "justsessions-claude-1")
        let remote = tab("Remote", project: apiProject, tmuxName: "justsessions-codex-2")
        let terminal = tab("zsh", project: appProject, provider: nil)
        let result = window([running, remote, terminal], openable: ["justsessions-claude-1"])
        let tabsByTitle = Dictionary(uniqueKeysWithValues: result.groups.flatMap(\.tabs).map { ($0.title, $0) })

        #expect(tabsByTitle["Running"]?.sessionID == "justsessions-claude-1")
        #expect(tabsByTitle["Remote"]?.sessionID == nil)
        #expect(tabsByTitle["zsh"]?.sessionID == nil)
        #expect(tabsByTitle["zsh"]?.toolName == nil)
        #expect(tabsByTitle["Remote"]?.toolName == "Claude Code")
    }

    @Test func runStatusesKeepTheMacsMarks() {
        let statuses: [SessionRunStatus] = [
            .running(.working), .running(.needsInput(reason: nil)), .running(.idle), .running(nil), .finishedUnseen, .ended,
            .waitingToBeShown,
        ]
        #expect(
            statuses.map(PhoneTabStatus.init) == [.working, .waiting, .idle, .idle, .finishedUnseen, .ended, .notStarted]
        )
    }
}
