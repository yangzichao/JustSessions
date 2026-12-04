import CoreGraphics
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct FilesPanelTabMenuTitlesTests {
    private let size = FilesPanelWindowFixture.size
    private let rightPanelWidth: CGFloat = 360
    private let bottomPanelTop: CGFloat = 300
    private let headerMiddleBelowPanelTop: CGFloat = 16
    private let secondGroupTabRowMiddleBelowPanelTop: CGFloat = 48
    private let firstTabMiddleFromGroupsLeadingEdge: CGFloat = 38

    private var filesTabAtTheRight: CGPoint {
        CGPoint(x: size.width - rightPanelWidth + firstTabMiddleFromGroupsLeadingEdge, y: headerMiddleBelowPanelTop)
    }
    private var filesTabAtTheBottom: CGPoint {
        CGPoint(x: firstTabMiddleFromGroupsLeadingEdge, y: bottomPanelTop + headerMiddleBelowPanelTop)
    }
    private var changesTabInTheRightGroupAtTheBottom: CGPoint {
        CGPoint(x: size.width / 2 + firstTabMiddleFromGroupsLeadingEdge, y: bottomPanelTop + secondGroupTabRowMiddleBelowPanelTop)
    }

    @Test func aTabSplitsDownAtTheRightAndRightAtTheBottom() async throws {
        let rightFixture = try FilesPanelWindowFixture()
        defer { rightFixture.close() }
        try await rightFixture.show()
        #expect(try rightFixture.contextMenuTitles(at: filesTabAtTheRight) == ["Split Down"])

        let bottomFixture = try FilesPanelWindowFixture(position: .bottom)
        defer { bottomFixture.close() }
        try await bottomFixture.show()
        #expect(try bottomFixture.contextMenuTitles(at: filesTabAtTheBottom) == ["Split Right"])
    }

    @Test func withTwoGroupsAtTheBottomATabMovesToTheGroupOnItsLeftOrRight() async throws {
        let fixture = try FilesPanelWindowFixture(position: .bottom)
        defer { fixture.close() }
        try await fixture.show()
        try await fixture.splitIntoTwoGroups()

        #expect(try fixture.contextMenuTitles(at: filesTabAtTheBottom) == ["Move to Group on the Right"])
        #expect(try fixture.contextMenuTitles(at: changesTabInTheRightGroupAtTheBottom) == ["Move to Group on the Left"])
    }

    @Test func withTwoGroupsAtTheRightTheUpperGroupsTabMovesBelow() async throws {
        let fixture = try FilesPanelWindowFixture()
        defer { fixture.close() }
        try await fixture.show()
        try await fixture.splitIntoTwoGroups()

        #expect(try fixture.contextMenuTitles(at: filesTabAtTheRight) == ["Move to Group Below"])
    }
}
