import CoreGraphics
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized, .oneSyntheticMouseDragAtATime)
struct FilesPanelHeaderDockingTests {
    private let size = FilesPanelWindowFixture.size
    private let rightPanelWidth: CGFloat = 360
    private let bottomPanelHeight: CGFloat = 300
    private let headerMiddle: CGFloat = 16

    private var rightPanelLeadingEdge: CGFloat { size.width - rightPanelWidth }
    private var rightHeaderEmptySpace: CGPoint { CGPoint(x: size.width - 130, y: headerMiddle) }
    private var changesTabInTheRightHeader: CGPoint { CGPoint(x: rightPanelLeadingEdge + 110, y: headerMiddle) }
    private var bottomHeaderEmptySpace: CGPoint { CGPoint(x: size.width / 2, y: size.height - bottomPanelHeight + headerMiddle) }

    @Test func draggingTheHeaderToTheBottomMovesThePanelThereAndBack() async throws {
        let fixture = try FilesPanelWindowFixture()
        defer { fixture.close() }
        try await fixture.show()

        try await fixture.drag(from: rightHeaderEmptySpace, to: CGPoint(x: size.width / 2, y: size.height - 20))
        #expect(fixture.savedPosition == .bottom)
        try await fixture.drag(from: bottomHeaderEmptySpace, to: CGPoint(x: size.width - 20, y: size.height / 2))
        #expect(fixture.savedPosition == .right)
    }

    @Test func aDragLetGoInTheMiddleLeavesThePanelWhereItIs() async throws {
        let fixture = try FilesPanelWindowFixture()
        defer { fixture.close() }
        try await fixture.show()

        try await fixture.drag(from: rightHeaderEmptySpace, to: CGPoint(x: size.width / 3, y: size.height / 2))
        #expect(fixture.savedPosition == nil)
    }

    @Test func draggingATabInTheHeaderMovesTheTabAndLeavesThePanel() async throws {
        let fixture = try FilesPanelWindowFixture()
        defer { fixture.close() }
        try await fixture.show()

        try await fixture.drag(from: changesTabInTheRightHeader, to: CGPoint(x: rightPanelLeadingEdge + 12, y: headerMiddle))
        #expect(fixture.tabItemsByGroup == [[.changes, .files]])
        try await fixture.drag(from: changesTabInTheRightHeader, to: CGPoint(x: size.width / 2, y: size.height - 20))
        #expect(fixture.savedPosition == nil)
    }
}
