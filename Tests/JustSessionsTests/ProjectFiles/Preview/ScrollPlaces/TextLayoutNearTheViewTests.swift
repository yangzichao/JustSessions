import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct TextLayoutNearTheViewTests {
    private static let lines = (0..<4_000).map { "    let value\($0) = compute(\($0), named: \"a fairly long argument that wraps\")" }

    private static func code() -> AnyView { AnyView(ProjectFileTextPreview(text: lines.joined(separator: "\n"))) }

    private static func diff() -> AnyView {
        let diff = ProjectFileDiff(
            lines: [.hunk("@@ -1,0 +1,4000 @@")] + lines.map { .added($0) }, isBinary: false, isTruncated: false)
        return AnyView(ProjectFileDiffTextView(diff: diff))
    }

    private struct LineStartInSight: Equatable {
        let lineIndex: Int
        let top: CGFloat
    }

    private func lineStartsInSight(_ fixture: LineNumberGutterFixture) -> [LineStartInSight] {
        fixture.shownRows.filter { !$0.numbers.isEmpty }.map { LineStartInSight(lineIndex: $0.lineIndex, top: $0.frame.minY) }
    }

    private func showLine(_ lineIndex: Int, in fixture: LineNumberGutterFixture) async throws {
        let textView = try #require(fixture.textView)
        textView.scrollRangeToVisible((textView.string as NSString).range(of: "value\(lineIndex) "))
        try await fixture.settle()
        #expect(lineStartsInSight(fixture).contains { abs($0.lineIndex - lineIndex) <= 1 })
    }

    @Test(arguments: [code, diff])
    func resizingFarDownAFileDoesNotLayOutTheTextAboveTheView(_ view: @MainActor () -> AnyView) async throws {
        let fixture = LineNumberGutterFixture(view(), width: 520, height: 600)
        defer { fixture.close() }
        try await fixture.settle()
        try await showLine(3_000, in: fixture)
        let firstLine = try #require(lineStartsInSight(fixture).first)

        fixture.resize(toWidth: 480)
        fixture.window.displayIfNeeded()

        #expect(lineStartsInSight(fixture).first?.lineIndex == firstLine.lineIndex)
        let characterCount = try #require(fixture.textView).textLength
        #expect(try #require(fixture.laidOutCharacterCount) < characterCount / 4)

        try await fixture.settle()
        #expect(fixture.laidOutCharacterCount == characterCount)
        #expect(lineStartsInSight(fixture).first?.lineIndex == firstLine.lineIndex)
    }

    @Test(arguments: [code, diff])
    func scrollingWhileTheRestIsLaidOutStaysWhereTheReaderScrolled(_ view: @MainActor () -> AnyView) async throws {
        let fixture = LineNumberGutterFixture(view(), width: 520, height: 600)
        defer { fixture.close() }
        try await fixture.settle()
        try await showLine(3_000, in: fixture)
        let characterCount = try #require(fixture.textView).textLength
        let clipView = try #require(fixture.scrollView).contentView

        fixture.resize(toWidth: 400)
        try await ProjectFilesWaiting.until { fixture.laidOutCharacterCount ?? 0 > characterCount / 4 }
        #expect(try #require(fixture.laidOutCharacterCount) < characterCount)
        try fixture.scroll(toY: clipView.bounds.minY + 5_000)
        fixture.window.displayIfNeeded()
        let line = try #require(lineStartsInSight(fixture).first)
        try await fixture.settle()

        #expect(lineStartsInSight(fixture).first == line)
    }

    @Test(arguments: [code, diff])
    func scrollingUpIntoTextNotLaidOutYetMovesItByTheDistanceScrolled(_ view: @MainActor () -> AnyView) async throws {
        let fixture = LineNumberGutterFixture(view(), width: 520, height: 600)
        defer { fixture.close() }
        try await fixture.settle()
        try await showLine(3_000, in: fixture)
        let clipView = try #require(fixture.scrollView).contentView
        let characterCount = try #require(fixture.textView).textLength
        fixture.resize(toWidth: 480)

        for step in 1...40 {
            let line = try #require(lineStartsInSight(fixture).first)
            try fixture.scroll(toY: clipView.bounds.minY - 150)
            fixture.window.displayIfNeeded()
            let sameLine = try #require(lineStartsInSight(fixture).first { $0.lineIndex == line.lineIndex })
            #expect(abs(sameLine.top - line.top - 150) < 1, "step \(step)")
        }
        #expect(try #require(fixture.laidOutCharacterCount) < characterCount / 4)
    }
}
