import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct FilesPanelSplitTests {
    private let panelSize = CGSize(width: 360, height: 600)
    private let middleColumn: CGFloat = 180
    private let savedFractionKey = "filesPanelTreeFraction"

    private func split(showsPreview: Bool) -> some View {
        FilesPanelSplit(showsBottom: showsPreview) {
            Color.red
        } bottom: {
            Color.blue
        }
    }

    @Test func withoutAnOpenFileTheListFillsThePanel() async throws {
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: split(showsPreview: false))
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        #expect(
            try rendered.colorValue(atX: middleColumn, y: panelSize.height - 5) == rendered.colorValue(atX: middleColumn, y: 5))
    }

    @Test func anOpenFileShowsBelowAListTwoFifthsTall() async throws {
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: split(showsPreview: true))
        defer { fixture.close() }

        try expectPreview(in: try await fixture.capture(), belowAListOfHeight: 240)
    }

    @Test func theOpenFileKeepsAtLeast160Points() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: panelSize, savedSettings: [savedFractionKey: 0.9], content: split(showsPreview: true))
        defer { fixture.close() }

        try expectPreview(in: try await fixture.capture(), belowAListOfHeight: panelSize.height - 160)
    }

    @Test func theListKeepsAtLeast96Points() async throws {
        let fixture = try PanelLayoutRenderingFixture(
            size: panelSize, savedSettings: [savedFractionKey: 0.05], content: split(showsPreview: true))
        defer { fixture.close() }

        try expectPreview(in: try await fixture.capture(), belowAListOfHeight: 96)
    }

    @Test func whenBothCantKeepTheirMinimumsTheOpenFileFillsThePanel() async throws {
        let shortPanel = CGSize(width: panelSize.width, height: 200)
        let fixture = try PanelLayoutRenderingFixture(size: shortPanel, content: split(showsPreview: true))
        defer { fixture.close() }
        let rendered = try await fixture.capture()

        let previewColor = try rendered.colorValue(atX: middleColumn, y: shortPanel.height - 5)
        #expect(try rendered.colorValue(atX: middleColumn, y: 5) == previewColor)
    }

    private func expectPreview(
        in rendered: RenderedPanelLayout, belowAListOfHeight listHeight: CGFloat, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let listColor = try rendered.colorValue(atX: middleColumn, y: 5)
        let previewColor = try rendered.colorValue(atX: middleColumn, y: panelSize.height - 5)
        #expect(listColor != previewColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: middleColumn, y: listHeight - 4) == listColor, sourceLocation: sourceLocation)
        #expect(try rendered.colorValue(atX: middleColumn, y: listHeight + 4) == previewColor, sourceLocation: sourceLocation)
    }
}
