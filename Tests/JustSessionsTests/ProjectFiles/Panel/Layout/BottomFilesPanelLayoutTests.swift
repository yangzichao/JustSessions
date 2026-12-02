import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct BottomFilesPanelLayoutTests {
    private let windowSize = CGSize(width: 1000, height: 600)
    private let middleColumn: CGFloat = 500
    private let atBottom: [String: Any] = [FilesPanelPosition.userDefaultsKey: FilesPanelPosition.bottom.rawValue]
    private let savedHeightKey = "filesPanelHeight"

    private func layout(isPanelExpanded: Bool = false) -> some View {
        ResizableFilesPanelLayout(isPanelShown: true, isPanelExpanded: isPanelExpanded) {
            Color.red
        } panel: {
            Color.blue
        }
    }

    @Test func aPanelAtTheBottomOpensBelowTheTerminalAtTheDefaultHeight() async throws {
        let fixture = try PanelLayoutRenderingFixture(size: windowSize, savedSettings: atBottom, content: layout())
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        try expectPanel(in: rendered, startingAt: windowSize.height - 300)
        #expect(try rendered.colorValue(atX: windowSize.width - 5, y: 20) == rendered.colorValue(atX: 5, y: 20))
    }

    @Test func aPanelAtTheBottomOpensAtTheSavedHeight() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize, savedSettings: atBottom.merging([savedHeightKey: 240.0]) { $1 }, content: layout())
        defer { fixture.close() }

        try expectPanel(in: try await fixture.capture(), startingAt: windowSize.height - 240)
    }

    @Test func aSavedHeightBelowTheMinimumOpensAtTheMinimum() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize, savedSettings: atBottom.merging([savedHeightKey: 80.0]) { $1 }, content: layout())
        defer { fixture.close() }

        try expectPanel(in: try await fixture.capture(), startingAt: windowSize.height - 200)
    }

    @Test func aTallPanelStillLeavesTheTerminal200Points() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize, savedSettings: atBottom.merging([savedHeightKey: 550.0]) { $1 }, content: layout())
        defer { fixture.close() }

        try expectPanel(in: try await fixture.capture(), startingAt: 200 + 1)
    }

    @Test func theHeightHandleTakesTheMouseOnlyAtThePanelsTopEdge() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize, savedSettings: atBottom,
            content: ResizableFilesPanelLayout(isPanelShown: true) {
                Color.red
            } panel: {
                AppKitPanel()
            })
        defer { fixture.close() }
        try await fixture.settle()
        let panelTopEdge = windowSize.height - 300

        let viewUnderHandle = fixture.hitView(at: CGPoint(x: middleColumn, y: panelTopEdge + 2))
        #expect(viewUnderHandle != nil)
        #expect(!(viewUnderHandle is AppKitPanelView))
        #expect(fixture.hitView(at: CGPoint(x: middleColumn, y: panelTopEdge + 20)) is AppKitPanelView)
    }

    @Test func anExpandedPanelAtTheBottomCoversTheTerminalWhichKeepsItsHeight() async throws {
        let terminalSize = SizeRecorder()
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize, savedSettings: atBottom,
            content: ResizableFilesPanelLayout(isPanelShown: true, isPanelExpanded: true) {
                Color.red.onGeometryChange(for: CGSize.self, of: \.size) { terminalSize.size = $0 }
            } panel: {
                Color.blue
            })
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        #expect(try rendered.colorValue(atX: middleColumn, y: 5) == rendered.colorValue(atX: middleColumn, y: windowSize.height - 5))
        #expect(terminalSize.size == CGSize(width: windowSize.width, height: windowSize.height - 300 - 1))
    }

    @Test func movingThePanelKeepsTheTerminalAndThePanelViews() async throws {
        let terminal = CountingAppKitView.Maker()
        let panel = CountingAppKitView.Maker()
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize,
            content: ResizableFilesPanelLayout(isPanelShown: true) {
                CountingAppKitView(maker: terminal)
            } panel: {
                CountingAppKitView(maker: panel)
            })
        defer { fixture.close() }
        try await fixture.settle()
        let terminalView = try #require(terminal.madeViews.first)
        let panelView = try #require(panel.madeViews.first)
        #expect(panelView.frame.width == 360)

        fixture.save(FilesPanelPosition.bottom.rawValue, forKey: FilesPanelPosition.userDefaultsKey)
        try await fixture.settle()

        #expect(terminal.madeViews.count == 1)
        #expect(panel.madeViews.count == 1)
        #expect(terminalView.window != nil)
        #expect(panelView.window != nil)
        #expect(panelView.frame.size == CGSize(width: windowSize.width, height: 300))
        #expect(terminalView.frame.size == CGSize(width: windowSize.width, height: windowSize.height - 300 - 1))
    }

    private func expectPanel(
        in rendered: RenderedPanelLayout, startingAt topEdge: CGFloat, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let terminalColor = try rendered.colorValue(atX: middleColumn, y: 5)
        let panelColor = try rendered.colorValue(atX: middleColumn, y: windowSize.height - 5)
        #expect(terminalColor != panelColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: middleColumn, y: topEdge - 4) == terminalColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: middleColumn, y: topEdge + 2) == panelColor, sourceLocation: sourceLocation)
    }
}

@MainActor
private final class SizeRecorder {
    var size: CGSize?
}

private struct CountingAppKitView: NSViewRepresentable {
    @MainActor
    final class Maker {
        var madeViews: [NSView] = []
    }

    let maker: Maker

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        maker.madeViews.append(view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
