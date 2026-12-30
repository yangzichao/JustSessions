import Foundation
import Testing

@testable import JustSessions

@MainActor
struct SidebarFollowsShownSessionTests {
    @Test(arguments: [SessionHost.thisMac, .ssh("devbox")])
    func showingASessionScrollsItsRowIntoSightPastTheSessionLimit(on host: SessionHost) async throws {
        let fixture = try HostedSidebarFixture(listedOn: host)
        defer { fixture.close() }
        let session = fixture.conversation(session: 13, ofProject: 17)
        try await fixture.settle()
        #expect(!fixture.isInSight(.conversation(id: session.id)))

        fixture.controls.sessionSelection.selectOnly(session.id)
        try await fixture.settle { fixture.isInSight(.conversation(id: session.id)) }

        #expect(fixture.isInSight(.conversation(id: session.id)))
    }

    @Test func theListStaysPutWhenTheSessionsRowIsAlreadyInSight() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        fixture.controls.sessionSelection.selectOnly(fixture.conversation(session: 1, ofProject: 0).id)
        try await fixture.settle()
        let boundsBefore = fixture.projectListVisibleBounds

        fixture.controls.sessionSelection.selectOnly(fixture.conversation(session: 3, ofProject: 0).id)
        try await fixture.settle()

        #expect(boundsBefore != nil)
        #expect(fixture.projectListVisibleBounds == boundsBefore)
    }
}
