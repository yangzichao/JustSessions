import Foundation
import Testing

@testable import JustSessions

@MainActor
struct SidebarFollowsShownTabTests {
    @Test(arguments: [SessionHost.thisMac, .ssh("devbox")])
    func showingATabScrollsItsSessionsRowIntoSightPastTheSessionLimit(on host: SessionHost) async throws {
        let fixture = try HostedSidebarFixture(listedOn: host)
        defer { fixture.close() }
        let nearSession = fixture.conversation(session: 1, ofProject: 0)
        let farSession = fixture.conversation(session: 13, ofProject: 17)
        let nearTab = fixture.openTab(running: nearSession)
        let farTab = fixture.openTab(running: farSession)

        fixture.store.selectTerminal(nearTab.id)
        try await fixture.settle { fixture.isInSight(.conversation(id: nearSession.id)) }
        #expect(fixture.isInSight(.conversation(id: nearSession.id)))
        #expect(!fixture.isInSight(.conversation(id: farSession.id)))

        fixture.store.selectTerminal(farTab.id)
        try await fixture.settle { fixture.isInSight(.conversation(id: farSession.id)) }
        #expect(fixture.isInSight(.conversation(id: farSession.id)))

        fixture.store.selectTerminal(nearTab.id)
        try await fixture.settle { fixture.isInSight(.conversation(id: nearSession.id)) }
        #expect(fixture.isInSight(.conversation(id: nearSession.id)))
    }

    @Test func theListStaysPutWhenTheRowIsAlreadyInSight() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        let firstTab = fixture.openTab(running: fixture.conversation(session: 1, ofProject: 0))
        let secondTab = fixture.openTab(running: fixture.conversation(session: 3, ofProject: 0))
        fixture.store.selectTerminal(firstTab.id)
        try await fixture.settle()
        let boundsBefore = fixture.projectListVisibleBounds

        fixture.store.selectTerminal(secondTab.id)
        try await fixture.settle()

        #expect(boundsBefore != nil)
        #expect(fixture.projectListVisibleBounds == boundsBefore)
    }

    @Test func scrollingAwayFromTheShownTabsRowIsLeftAlone() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        let farSession = fixture.conversation(session: 2, ofProject: 17)
        fixture.openTab(running: farSession)
        try await fixture.settle { fixture.isInSight(.conversation(id: farSession.id)) }
        #expect(fixture.isInSight(.conversation(id: farSession.id)))

        try await fixture.turnWheelOverProjectList(by: 200, turns: 8)
        fixture.store.rename(fixture.conversation(session: 0, ofProject: 0), to: "Renamed")
        try await fixture.settle()

        #expect(fixture.projectListVisibleBounds?.minY == 0)
    }

    @Test func showingATabExpandsTheCollapsedProjectThatListsItsSession() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        let session = fixture.conversation(session: 1, ofProject: 17)

        fixture.openTab(running: session, startedIn: fixture.conversation(session: 0, ofProject: 0).projectPath)
        try await fixture.settle { fixture.isInSight(.conversation(id: session.id)) }

        #expect(fixture.isInSight(.conversation(id: session.id)))
    }

    @Test func showingAPlainTerminalScrollsToItsProjectsRow() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        let project = fixture.conversation(session: 0, ofProject: 17)
        let projectRow = SidebarRowID.project(path: project.projectDirectoryKey)
        try await fixture.settle()
        #expect(!fixture.isInSight(projectRow))

        fixture.openPlainTerminal(in: project.projectPath)
        try await fixture.settle { fixture.isInSight(projectRow) }

        #expect(fixture.isInSight(projectRow))
    }

    @Test func resumingASessionUnderOtherProjectsScrollsToItsRow() async throws {
        let fixture = try HostedSidebarFixture(projectCount: OtherProjectsSplit.mostProjectsListedWithoutOtherProjects + 10)
        defer { fixture.close() }
        let session = fixture.conversation(session: 12, ofProject: OtherProjectsSplit.mostProjectsListedWithoutOtherProjects + 5)
        try await fixture.settle()
        #expect(!fixture.isInSight(.project(path: session.projectDirectoryKey)))

        fixture.openTab(running: session)
        try await fixture.settle { fixture.isInSight(.conversation(id: session.id)) }

        #expect(fixture.isInSight(.conversation(id: session.id)))
    }

    @Test func openTabsFollowsTheShownTab() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        for project in 0..<20 { fixture.openTab(running: fixture.conversation(session: 0, ofProject: project)) }
        let firstTabID = try #require(fixture.store.terminalSessions.first?.id)
        let lastTabID = try #require(fixture.store.terminalSessions.last?.id)

        fixture.store.selectTerminal(firstTabID)
        try await fixture.settle()
        let boundsAtFirstTab = try #require(fixture.openTabListVisibleBounds)
        fixture.store.selectTerminal(lastTabID)
        try await fixture.settle { fixture.openTabListVisibleBounds.map { $0.minY > boundsAtFirstTab.maxY } ?? false }
        let boundsAtLastTab = try #require(fixture.openTabListVisibleBounds)

        #expect(boundsAtLastTab.minY > boundsAtFirstTab.maxY)
    }

    @Test func showingATabDropsTheSelectionOfAnotherSession() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        let tab = fixture.openTab(running: fixture.conversation(session: 1, ofProject: 0))
        fixture.store.selectTerminal(nil)
        fixture.controls.sessionSelection.selectOnly(fixture.conversation(session: 4, ofProject: 0).id)
        try await fixture.settle()

        fixture.store.selectTerminal(tab.id)
        try await fixture.settle { fixture.controls.sessionSelection.isEmpty }

        #expect(fixture.controls.sessionSelection.isEmpty)
    }

    @Test func showingATabKeepsTheSelectionOfItsOwnSession() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        let session = fixture.conversation(session: 1, ofProject: 0)
        let tab = fixture.openTab(running: session)
        fixture.store.selectTerminal(nil)
        fixture.controls.sessionSelection.selectOnly(session.id)
        try await fixture.settle()

        fixture.store.selectTerminal(tab.id)
        try await fixture.settle()

        #expect(fixture.controls.sessionSelection.onlySelectedConversationID == session.id)
    }
}
