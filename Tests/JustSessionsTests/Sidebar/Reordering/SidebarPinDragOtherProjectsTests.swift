import CoreGraphics
import Foundation
import Testing

@testable import JustSessions

struct SidebarPinDragOtherProjectsTests {
    private let rowHeight: CGFloat = 30
    private let rowStep: CGFloat = 31

    @Test func aProjectDraggedAboveTheOtherProjectsRowMovesOut() throws {
        let drag = try #require(makeDrag(of: "x", move: .outOfOtherProjects, pointerY: 75))

        #expect(drag.placement == nil)
        #expect(drag.otherProjectsLanding == .outOfOtherProjects)
        #expect(drag.landingEdgeY == otherProjectsRowTop)
    }

    @Test func aProjectDraggedAmongThePinnedOnesIsPinnedThereInstead() throws {
        let drag = try #require(makeDrag(of: "x", move: .outOfOtherProjects, pointerY: 5))

        #expect(drag.placement == .before("a"))
        #expect(drag.otherProjectsLanding == nil)
    }

    @Test func aProjectStillUnderTheOtherProjectsRowStaysThere() throws {
        let drag = try #require(makeDrag(of: "x", move: .outOfOtherProjects, pointerY: otherProjectsRowTop + 40))

        #expect(drag.otherProjectsLanding == nil)
        #expect(drag.landingEdgeY == nil)
    }

    @Test func aListedProjectDroppedOnTheOtherProjectsRowMovesIn() throws {
        let overTheRow = try #require(makeDrag(of: "c", move: .intoOtherProjects, pointerY: otherProjectsRowTop + 10))
        let overTheRowsUnderIt = try #require(makeDrag(of: "c", move: .intoOtherProjects, pointerY: otherProjectsRowTop + 70))
        let pastTheHost = try #require(makeDrag(of: "c", move: .intoOtherProjects, pointerY: 1_000))

        #expect(overTheRow.otherProjectsLanding == .intoOtherProjects)
        #expect(overTheRow.landingEdgeY == nil)
        #expect(overTheRowsUnderIt.otherProjectsLanding == .intoOtherProjects)
        #expect(pastTheHost.otherProjectsLanding == nil)
    }

    @MainActor
    @Test func theDraggedCopyHidesWhileDroppingOnTheOtherProjectsRow() throws {
        let overTheRow = try #require(makeDrag(of: "c", move: .intoOtherProjects, pointerY: otherProjectsRowTop + 10))
        let amongTheListed = try #require(makeDrag(of: "c", move: .intoOtherProjects, pointerY: 75))

        #expect(pinDragging(overTheRow).ghostOffset(of: .project(path: "c")) == nil)
        #expect(pinDragging(amongTheListed).ghostOffset(of: .project(path: "c")) != nil)
    }

    @Test func aListedProjectHeldAmongTheListedOnesMovesNowhere() throws {
        let drag = try #require(makeDrag(of: "c", move: .intoOtherProjects, pointerY: 75))

        #expect(drag.otherProjectsLanding == nil)
        #expect(drag.placement == nil)
    }

    @Test func nothingMovesWhileThePointerIsBesideTheList() throws {
        var drag = try #require(makeDrag(of: "x", move: .outOfOtherProjects, pointerY: 75))
        drag.movePointer(to: CGPoint(x: 400, y: 75))

        #expect(drag.otherProjectsLanding == nil)
    }

    @Test func aProjectThatCannotMoveHasNoOtherProjectsLanding() throws {
        let drag = try #require(makeDrag(of: "c", move: nil, pointerY: otherProjectsRowTop + 10))

        #expect(drag.otherProjectsLanding == nil)
    }

    private let listed = ["a", "b", "c"]
    private let other = ["x", "y"]

    private var otherProjectsRowTop: CGFloat { CGFloat(listed.count) * rowStep }

    private func makeDrag(of draggedID: String, move: OtherProjectsMove?, pointerY: CGFloat) -> SidebarPinDrag? {
        let rows =
            [SidebarPinDrag.Row(rowID: .project(path: "a"), pinID: "a", isPinned: true)]
            + (listed.dropFirst() + other).map { SidebarPinDrag.Row(rowID: .project(path: $0), pinID: $0, isPinned: false) }
        var frames: [SidebarRowID: CGRect] = [:]
        for (index, id) in listed.enumerated() {
            frames[.project(path: id)] = row(at: CGFloat(index) * rowStep)
        }
        for (index, id) in other.enumerated() {
            frames[.project(path: id)] = row(at: otherProjectsRowTop + CGFloat(index + 1) * rowStep)
        }
        let otherProjectsRow = row(at: otherProjectsRowTop)
        let bottom = frames.values.map(\.maxY).max() ?? otherProjectsRow.maxY
        return SidebarPinDrag(
            scope: .projects(on: .thisMac),
            dragging: .project(path: draggedID),
            rows: rows,
            rowFrames: frames,
            scopeBottom: bottom,
            otherProjectsDropArea: move.map {
                SidebarPinDrag.OtherProjectsDropArea(rowFrame: otherProjectsRow, bottom: bottom, draggedProjectMove: $0)
            },
            pointerY: pointerY
        )
    }

    @MainActor
    private func pinDragging(_ drag: SidebarPinDrag) -> SidebarPinDragging {
        SidebarPinDragging(drag: drag, rowFrames: SidebarRowFrames(), onDrag: { _, _, _, _ in }, onDrop: {}, onCancel: {})
    }

    private func row(at y: CGFloat) -> CGRect {
        CGRect(x: 0, y: y, width: 200, height: rowHeight)
    }
}
