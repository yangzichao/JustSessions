import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct ResizableSidebarWidthTests {
    private let middleRow: CGFloat = 300
    private let savedWidthKey = "conversationSidebarWidth"
    private let dividerWidth: CGFloat = 1

    private func layout(detailNeedsAtLeast detailMinimumWidth: CGFloat = 0, detail: some View = Color.blue) -> some View {
        ResizableSidebarLayout(isSidebarHidden: false, detailNeedsAtLeast: detailMinimumWidth) {
            Color.red
        } detail: {
            detail
        }
    }

    @Test func aSidebarInAWideWindowOpensAtASavedWidthPast480Points() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: CGSize(width: 2400, height: 600), savedSettings: [savedWidthKey: 1200], content: layout())
        defer { fixture.close() }

        try expectSidebar(in: try await fixture.capture(), endingAt: 1200)
    }

    @Test func aWideSidebarStillLeavesTheDetail600Points() async throws {
        let windowWidth: CGFloat = 1000
        let fixture = try PanelLayoutRenderingFixture(
            size: CGSize(width: windowWidth, height: 600), savedSettings: [savedWidthKey: 900], content: layout())
        defer { fixture.close() }

        try expectSidebar(in: try await fixture.capture(), endingAt: windowWidth - 600 - dividerWidth)
    }

    @Test func aWideSidebarLeavesTheTerminal400PointsBesideTheFilesPanelAtTheRight() async throws {
        let windowWidth: CGFloat = 1200
        let filesPanelArea = ResizableFilesPanelLayout(isPanelShown: true) {
            Color.green
        } panel: {
            Color.yellow
        }
        let fixture = try PanelLayoutRenderingFixture(
            size: CGSize(width: windowWidth, height: 600), savedSettings: [savedWidthKey: 1100],
            content: layout(detailNeedsAtLeast: FilesPanelWidthLimits.narrowestAreaWithPanelAtRight, detail: filesPanelArea))
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        let sidebarEnd = windowWidth - FilesPanelWidthLimits.narrowestAreaWithPanelAtRight - dividerWidth
        let terminalStart = sidebarEnd + dividerWidth
        let terminalEnd = terminalStart + FilesPanelWidthLimits.minimumContentWidth
        let sidebarColor = try rendered.colorValue(atX: 5, y: middleRow)
        let terminalColor = try rendered.colorValue(atX: terminalStart + 4, y: middleRow)
        #expect(terminalColor != sidebarColor)
        #expect(try rendered.colorValue(atX: sidebarEnd - 4, y: middleRow) == sidebarColor)
        #expect(try rendered.colorValue(atX: terminalEnd - 4, y: middleRow) == terminalColor)
        #expect(try rendered.colorValue(atX: windowWidth - 5, y: middleRow) != terminalColor)
    }

    private func expectSidebar(
        in rendered: RenderedPanelLayout, endingAt sidebarEnd: CGFloat, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let sidebarColor = try rendered.colorValue(atX: 5, y: middleRow)
        let detailColor = try rendered.colorValue(atX: rendered.pointWidth - 5, y: middleRow)
        #expect(sidebarColor != detailColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: sidebarEnd - 4, y: middleRow) == sidebarColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: sidebarEnd + 4, y: middleRow) == detailColor, sourceLocation: sourceLocation)
    }
}
