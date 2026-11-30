import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct ShownFileRevealingTests {
    @MainActor @Observable
    final class ShownFile {
        var path: String?
    }

    private struct FileListWithPreview: View {
        let shownFile: ShownFile

        var body: some View {
            FilesPanelSplit(showsPreview: shownFile.path != nil) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(ShownFileRevealingTests.rowPaths, id: \.self) { path in
                            (path == shownFile.path ? Color.red : Color.white).frame(height: ShownFileRevealingTests.rowHeight)
                        }
                    }
                }
                .revealsShownFile(shownFile.path)
            } preview: {
                Color.blue
            }
        }
    }

    static let rowHeight: CGFloat = 20
    static let rowPaths = (0..<60).map { "/p/file-\($0).txt" }
    private let panelSize = CGSize(width: 360, height: 600)
    private let listHeightWithPreview: CGFloat = 240

    @Test func theClickedFileStaysInSightWhenThePreviewOpensBelowTheList() async throws {
        let shownFile = ShownFile()
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: FileListWithPreview(shownFile: shownFile))
        defer { fixture.close() }
        try await fixture.settle()

        shownFile.path = Self.rowPaths[25]

        try await waitUntilTheShownRowIsInTheList(fixture)
    }

    @Test func showingAFileFurtherDownScrollsTheListToIt() async throws {
        let shownFile = ShownFile()
        shownFile.path = Self.rowPaths[0]
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: FileListWithPreview(shownFile: shownFile))
        defer { fixture.close() }
        try await fixture.settle()

        shownFile.path = Self.rowPaths[45]

        try await waitUntilTheShownRowIsInTheList(fixture)
    }

    private func waitUntilTheShownRowIsInTheList(
        _ fixture: PanelLayoutRenderingFixture, sourceLocation: SourceLocation = #_sourceLocation
    ) async throws {
        let deadline = ContinuousClock.now + .seconds(10)
        while ContinuousClock.now < deadline {
            if try isShownRowInTheList(try await fixture.capture()) { return }
        }
        Issue.record("The shown file's row is not in the list above the preview", sourceLocation: sourceLocation)
    }

    private func isShownRowInTheList(_ rendered: RenderedPanelLayout) throws -> Bool {
        try stride(from: CGFloat(1), to: listHeightWithPreview - 4, by: 2).contains { y in
            let color = try rendered.colorValue(atX: panelSize.width / 2, y: y)
            return color >> 16 & 0xFF > 200 && color >> 8 & 0xFF < 80
        }
    }
}
