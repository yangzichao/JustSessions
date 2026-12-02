import CoreGraphics
import Testing

@testable import JustSessions

@MainActor
struct FilesPanelDockDragTests {
    private let area = CGRect(x: 100, y: 50, width: 900, height: 600)

    @Test func theThirdNearestAnEdgeDocksThePanelThere() {
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 950, y: 350), in: area) == .right)
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 550, y: 610), in: area) == .bottom)
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 550, y: 350), in: area) == nil)
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 150, y: 100), in: area) == nil)
    }

    @Test func inTheCornerTheNearerEdgeWinsForItsShareOfTheArea() {
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 980, y: 640), in: area) == .bottom)
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 995, y: 600), in: area) == .right)
    }

    @Test func outsideTheAreaNothingIsTargeted() {
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 1010, y: 350), in: area) == nil)
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 550, y: 660), in: area) == nil)
        #expect(FilesPanelDockDrag.target(for: CGPoint(x: 10, y: 10), in: .zero) == nil)
    }

    @Test func endingTheDragGivesTheTargetOnceAndClearsIt() {
        let drag = FilesPanelDockDrag()
        drag.area = area

        drag.update(pointer: CGPoint(x: 550, y: 640))
        #expect(drag.target == .bottom)
        #expect(drag.end() == .bottom)
        #expect(drag.target == nil)
        #expect(drag.end() == nil)
    }
}
