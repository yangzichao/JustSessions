import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct FilesPanelSideBySideSplitTests {
    private let panelSize = CGSize(width: 1000, height: 300)
    private let middleRow: CGFloat = 150
    private let savedFractionKey = "filesPanelTreeWidthFraction"

    private func split(showsDiff: Bool, position: FilesPanelPosition = .bottom) -> some View {
        FilesPanelSplit(showsSecond: showsDiff) {
            Color.red
        } second: {
            Color.blue
        }
        .environment(\.filesPanelPosition, position)
    }

    @Test func atTheBottomTheDiffShowsBesideAListThreeTenthsWide() async throws {
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: split(showsDiff: true))
        defer { fixture.close() }

        try expectDiff(in: try await fixture.capture(), besideAListOfWidth: 300)
    }

    @Test func theDiffKeepsAtLeast320PointsAndTheListAtLeast200() async throws {
        let wide = try PanelLayoutRenderingFixture(
            size: panelSize, savedSettings: [savedFractionKey: 0.95], content: split(showsDiff: true))
        defer { wide.close() }
        try expectDiff(in: try await wide.capture(), besideAListOfWidth: panelSize.width - 320)

        let narrow = try PanelLayoutRenderingFixture(
            size: panelSize, savedSettings: [savedFractionKey: 0.05], content: split(showsDiff: true))
        defer { narrow.close() }
        try expectDiff(in: try await narrow.capture(), besideAListOfWidth: 200)
    }

    @Test func whenBothCantKeepTheirMinimumsTheDiffFillsThePanel() async throws {
        let narrowPanel = CGSize(width: 500, height: panelSize.height)
        let fixture = try PanelLayoutRenderingFixture(size: narrowPanel, content: split(showsDiff: true))
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        #expect(try rendered.colorValue(atX: 5, y: middleRow) == rendered.colorValue(atX: narrowPanel.width - 5, y: middleRow))
    }

    @Test func eachArrangementKeepsItsOwnSavedSize() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: CGSize(width: 1000, height: 600), savedSettings: ["filesPanelTreeFraction": 0.5, savedFractionKey: 0.4],
            content: split(showsDiff: true, position: .right))
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        let listColor = try rendered.colorValue(atX: 500, y: 5)
        #expect(try rendered.colorValue(atX: 500, y: 296) == listColor)
        #expect(try rendered.colorValue(atX: 500, y: 304) != listColor)
    }

    private func expectDiff(
        in rendered: RenderedPanelLayout, besideAListOfWidth listWidth: CGFloat, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let listColor = try rendered.colorValue(atX: 5, y: middleRow)
        let diffColor = try rendered.colorValue(atX: panelSize.width - 5, y: middleRow)
        #expect(listColor != diffColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: listWidth - 4, y: middleRow) == listColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: listWidth + 4, y: middleRow) == diffColor, sourceLocation: sourceLocation)
    }
}
