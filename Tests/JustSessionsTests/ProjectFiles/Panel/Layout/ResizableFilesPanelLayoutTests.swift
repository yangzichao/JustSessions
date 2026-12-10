import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct ResizableFilesPanelLayoutTests {
    private let windowSize = CGSize(width: 1000, height: 600)
    private let middleRow: CGFloat = 300
    private let savedWidthKey = "filesPanelWidth"

    private func layout(isPanelShown: Bool) -> some View {
        ResizableFilesPanelLayout(isPanelShown: isPanelShown) {
            Color.red
        } panel: {
            Color.blue
        }
    }

    @Test func aHiddenPanelLeavesTheWholeWidthToTheTerminal() async throws {
        let fixture = try PanelLayoutRenderingFixture(size: windowSize, content: layout(isPanelShown: false))
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        #expect(try rendered.colorValue(atX: windowSize.width - 5, y: middleRow) == rendered.colorValue(atX: 5, y: middleRow))
    }

    @Test func aShownPanelOpensAtTheDefaultWidth() async throws {
        let fixture = try PanelLayoutRenderingFixture(size: windowSize, content: layout(isPanelShown: true))
        defer { fixture.close() }

        try expectPanel(in: try await fixture.capture(), startingAt: windowSize.width - 360)
    }

    @Test func aShownPanelOpensAtTheSavedWidth() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize, savedSettings: [savedWidthKey: 500], content: layout(isPanelShown: true))
        defer { fixture.close() }

        try expectPanel(in: try await fixture.capture(), startingAt: windowSize.width - 500)
    }

    @Test func aSavedWidthBelowTheMinimumOpensAtTheMinimum() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize, savedSettings: [savedWidthKey: 100], content: layout(isPanelShown: true))
        defer { fixture.close() }

        try expectPanel(in: try await fixture.capture(), startingAt: windowSize.width - 260)
    }

    @Test func aWidePanelStillLeavesTheTerminal400Points() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize, savedSettings: [savedWidthKey: 700], content: layout(isPanelShown: true))
        defer { fixture.close() }

        try expectPanel(in: try await fixture.capture(), startingAt: 400 + 1)
    }

    @Test func aPanelInAWideWindowOpensAtASavedWidthPast760Points() async throws {
        let wideWindowSize = CGSize(width: 2400, height: 600)
        let fixture = try PanelLayoutRenderingFixture(
            size: wideWindowSize, savedSettings: [savedWidthKey: 1500], content: layout(isPanelShown: true))
        defer { fixture.close() }

        try expectPanel(in: try await fixture.capture(), startingAt: wideWindowSize.width - 1500)
    }

    @Test func theWidthHandleTakesTheMouseOnlyAtThePanelsLeadingEdge() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize,
            content: ResizableFilesPanelLayout(isPanelShown: true) {
                Color.red
            } panel: {
                AppKitPanel()
            })
        defer { fixture.close() }
        try await fixture.settle()
        let panelLeadingEdge = windowSize.width - 360

        let viewUnderHandle = fixture.hitView(at: CGPoint(x: panelLeadingEdge + 4, y: middleRow))
        #expect(viewUnderHandle != nil)
        #expect(!(viewUnderHandle is AppKitPanelView))
        #expect(fixture.hitView(at: CGPoint(x: panelLeadingEdge + 20, y: middleRow)) is AppKitPanelView)
    }

    @Test func anExpandedPanelCoversTheTerminalWhichKeepsItsWidth() async throws {
        let terminalWidth = WidthRecorder()
        let fixture = try PanelLayoutRenderingFixture(
            size: windowSize,
            content: ResizableFilesPanelLayout(isPanelShown: true, isPanelExpanded: true) {
                Color.red.onGeometryChange(for: CGFloat.self, of: \.size.width) { terminalWidth.width = $0 }
            } panel: {
                Color.blue
            })
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        #expect(try rendered.colorValue(atX: 5, y: middleRow) == rendered.colorValue(atX: windowSize.width - 5, y: middleRow))
        #expect(terminalWidth.width == windowSize.width - 360 - 1)
    }

    private func expectPanel(
        in rendered: RenderedPanelLayout, startingAt leadingEdge: CGFloat, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let terminalColor = try rendered.colorValue(atX: 5, y: middleRow)
        let panelColor = try rendered.colorValue(atX: rendered.pointWidth - 5, y: middleRow)
        #expect(terminalColor != panelColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: leadingEdge - 4, y: middleRow) == terminalColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: leadingEdge + 2, y: middleRow) == panelColor, sourceLocation: sourceLocation)
    }
}

@MainActor
private final class WidthRecorder {
    var width: CGFloat?
}
