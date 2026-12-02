import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct FilesPanelDockHighlightTests {
    private let windowSize = CGSize(width: 1000, height: 600)

    @Test func whileTheHeaderIsHeldNearTheBottomTheBottomRowLightsUp() async throws {
        let dockDrag = FilesPanelDockDrag()
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize,
            content: ResizableFilesPanelLayout(isPanelShown: true, dockDrag: dockDrag) {
                Color(red: 1, green: 0, blue: 0)
            } panel: {
                Color(red: 0, green: 0, blue: 1)
            })
        defer { fixture.close() }
        let before = try await fixture.capture()
        let terminalBottomRow = CGPoint(x: 200, y: windowSize.height - 150)
        let terminalTop = CGPoint(x: 200, y: 100)
        let panelTop = CGPoint(x: windowSize.width - 100, y: 100)

        dockDrag.update(pointer: CGPoint(x: 500, y: windowSize.height - 20))
        #expect(dockDrag.target == .bottom)
        let during = try await capturedAfterAnimations(fixture)
        #expect(dockDrag.end() == .bottom)
        let after = try await capturedAfterAnimations(fixture)

        #expect(
            try during.colorValue(atX: terminalBottomRow.x, y: terminalBottomRow.y)
                != before.colorValue(atX: terminalBottomRow.x, y: terminalBottomRow.y))
        #expect(try during.colorValue(atX: terminalTop.x, y: terminalTop.y) == before.colorValue(atX: terminalTop.x, y: terminalTop.y))
        #expect(try during.colorValue(atX: panelTop.x, y: panelTop.y) == before.colorValue(atX: panelTop.x, y: panelTop.y))
        #expect(
            try after.colorValue(atX: terminalBottomRow.x, y: terminalBottomRow.y)
                == before.colorValue(atX: terminalBottomRow.x, y: terminalBottomRow.y))
    }

    @Test func theLayoutReportsItsAreaForTheDrag() async throws {
        let dockDrag = FilesPanelDockDrag()
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize,
            content: ResizableFilesPanelLayout(isPanelShown: true, dockDrag: dockDrag) {
                Color.red
            } panel: {
                Color.blue
            })
        defer { fixture.close() }
        try await fixture.settle()

        #expect(dockDrag.area == CGRect(origin: .zero, size: windowSize))
    }

    private func capturedAfterAnimations(_ fixture: PanelLayoutRenderingFixture) async throws -> RenderedPanelLayout {
        try await Task.sleep(for: .milliseconds(300))
        return try await fixture.capture()
    }
}
