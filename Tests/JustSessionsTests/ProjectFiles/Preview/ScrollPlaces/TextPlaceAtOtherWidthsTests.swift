import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct TextPlaceAtOtherWidthsTests {
    private static let lines = (0..<2_000).map { "    let value\($0) = compute(\($0), named: \"a fairly long argument that wraps\")" }

    private static func code(at place: FilesPanelScrollPlace?, recordPlace: @escaping (FilesPanelScrollPlace) -> Void) -> AnyView {
        AnyView(ProjectFileTextPreview(text: lines.joined(separator: "\n"), place: place, recordPlace: recordPlace))
    }

    private static func diff(at place: FilesPanelScrollPlace?, recordPlace: @escaping (FilesPanelScrollPlace) -> Void) -> AnyView {
        let diff = ProjectFileDiff(
            lines: [.hunk("@@ -1,0 +1,2000 @@")] + lines.map { .added($0) }, isBinary: false, isTruncated: false)
        return AnyView(ProjectFileDiffTextView(diff: diff, place: place, recordPlace: recordPlace))
    }

    private struct LineInSight: Equatable {
        let lineIndex: Int
        let top: CGFloat
    }

    private func firstLineInSight(_ fixture: LineNumberGutterFixture) throws -> LineInSight {
        let row = try #require(fixture.shownRows.first)
        return LineInSight(lineIndex: row.lineIndex, top: row.frame.minY)
    }

    @Test(arguments: [code(at:recordPlace:), diff(at:recordPlace:)])
    func draggingTheEdgeAndBackLeavesTheTextWhereItWasRead(
        _ view: @MainActor (FilesPanelScrollPlace?, @escaping (FilesPanelScrollPlace) -> Void) -> AnyView
    ) async throws {
        let places = FilesPanelScrollPlaces()
        let fixture = LineNumberGutterFixture(view(nil) { places[.fileList] = $0 }, width: 520, height: 600)
        defer { fixture.close() }
        try await fixture.settle()
        try fixture.scroll(toY: 12_345)
        try await fixture.settle()
        let line = try firstLineInSight(fixture)

        for width in stride(from: CGFloat(520), through: 300, by: -20) {
            fixture.resize(toWidth: width)
            #expect(try firstLineInSight(fixture) == line, "width \(width)")
        }
        for width in [CGFloat(300), 900, 700, 520] {
            fixture.resize(toWidth: width)
            try await fixture.settle()
        }
        #expect(try firstLineInSight(fixture) == line)

        fixture.resize(toWidth: 400)
        try await fixture.settle()
        let reopened = LineNumberGutterFixture(view(places[.fileList]) { _ in }, width: 520, height: 600)
        defer { reopened.close() }
        try await reopened.settle()
        #expect(try firstLineInSight(reopened) == line)
    }

    @Test func scrollingAtTheNewWidthMovesThePlace() async throws {
        let fixture = LineNumberGutterFixture(Self.code(at: nil) { _ in }, width: 520, height: 600)
        defer { fixture.close() }
        try await fixture.settle()
        try fixture.scroll(toY: 12_345)
        fixture.resize(toWidth: 400)
        try await fixture.settle()
        try fixture.scroll(toY: 4_000)
        let line = try firstLineInSight(fixture)

        fixture.resize(toWidth: 300)
        fixture.resize(toWidth: 400)
        try await fixture.settle()

        #expect(try firstLineInSight(fixture) == line)
    }

    @Test(arguments: [code(at:recordPlace:), diff(at:recordPlace:)])
    func aFileNotScrolledYetStaysAtItsTop(
        _ view: @MainActor (FilesPanelScrollPlace?, @escaping (FilesPanelScrollPlace) -> Void) -> AnyView
    ) async throws {
        let fixture = LineNumberGutterFixture(view(nil) { _ in }, width: 520, height: 600)
        defer { fixture.close() }
        try await fixture.settle()
        let clipView = try #require(fixture.scrollView).contentView
        #expect(clipView.bounds.minY == 0)

        for width in [CGFloat(400), 300, 700, 520] {
            fixture.resize(toWidth: width)
            try await fixture.settle()
            #expect(clipView.bounds.minY == 0, "width \(width)")
        }
    }
}
