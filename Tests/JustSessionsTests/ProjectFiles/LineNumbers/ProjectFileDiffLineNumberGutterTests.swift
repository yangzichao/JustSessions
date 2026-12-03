import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct ProjectFileDiffLineNumberGutterTests {
    private static let theme = ResolvedAppTheme(.justSessions)
    private static let colors = ProjectFileDiffColors(theme: theme, isDark: false)

    private static let diff = ProjectFileDiff(
        lines: [
            .hunk("@@ -8,3 +8,3 @@"),
            .context("let name: String"),
            .removed("var count = 0"),
            .added("var count = 1 // a comment long enough to wrap in a narrow diff pane, and then some more words"),
            .note(#"\ No newline at end of file"#),
        ], isBinary: false, isTruncated: false)

    private func shownDiff() async throws -> LineNumberGutterFixture {
        let fixture = LineNumberGutterFixture(
            ProjectFileDiffTextView(diff: Self.diff).environment(\.appTheme, Self.theme).environment(\.colorScheme, .light))
        try await fixture.settle()
        return fixture
    }

    @Test func eachLineShowsItsOldAndNewNumbersOnItsTintAndHunksAndNotesShowNone() async throws {
        let fixture = try await shownDiff()
        defer { fixture.close() }

        let rows = fixture.shownRows
        #expect(rows.map(\.lineIndex) == [0, 1, 2, 3, 3, 4])
        #expect(rows.map(\.numbers) == [[nil, nil], [8, 8], [9, nil], [nil, 9], [], [nil, nil]])
        #expect(
            rows.map(\.surface) == [
                Self.colors.hunkLineSurface, nil, Self.colors.removedLineSurface, Self.colors.addedLineSurface,
                Self.colors.addedLineSurface, nil,
            ])
        let ruler = try #require(fixture.ruler)
        #expect(
            ruler.frame.width
                == LineNumberRulerView.leadingPadding + 2 * ruler.columnWidth + LineNumberRulerView.columnGap
                + LineNumberRulerView.trailingPadding)
    }

    @Test func theTintRunsFromTheGutterAcrossTheText() async throws {
        let fixture = try await shownDiff()
        defer { fixture.close() }
        let ruler = try #require(fixture.ruler)
        let addedRow = try #require(fixture.shownRows.first { $0.lineIndex == 3 && $0.numbers.isEmpty })
        let rulerColor = try fixture.rulerColors()

        for x in [1, ruler.bounds.width - 1, ruler.bounds.width + 1, ruler.bounds.width + 4] {
            let color = try #require(rulerColor(CGPoint(x: x, y: addedRow.frame.midY)))
            #expect(color.greenComponent > color.redComponent + 0.05, "x \(x): \(color)")
        }
    }

    @Test func oldNumbersSitRightAlignedInTheFirstColumnAndNewNumbersInTheSecond() async throws {
        let fixture = try await shownDiff()
        defer { fixture.close() }
        let ruler = try #require(fixture.ruler)
        let rows = fixture.shownRows
        let rulerColor = try fixture.rulerColors()
        let oldColumnEnd = LineNumberRulerView.leadingPadding + ruler.columnWidth
        let newColumnEnd = oldColumnEnd + LineNumberRulerView.columnGap + ruler.columnWidth
        func inkedXs(inRow row: LineNumberGutterRow) -> [CGFloat] {
            var inkedXs: [CGFloat] = []
            for x in stride(from: 0, to: ruler.bounds.width, by: 0.5) {
                let isInked = stride(from: row.frame.minY + 1, to: row.frame.maxY - 1, by: 0.5).contains { y in
                    guard let color = rulerColor(CGPoint(x: x, y: y)), let surface = row.surface?.usingColorSpace(.sRGB) else {
                        return false
                    }
                    return abs(color.brightnessComponent - surface.brightnessComponent) > 0.2
                }
                if isInked { inkedXs.append(x) }
            }
            return inkedXs
        }

        let removedRowInk = inkedXs(inRow: rows[2])
        let addedRowInk = inkedXs(inRow: rows[3])

        #expect(try #require(removedRowInk.max()) > oldColumnEnd - 2)
        #expect(try #require(removedRowInk.max()) <= oldColumnEnd)
        #expect(try #require(addedRowInk.min()) > oldColumnEnd + LineNumberRulerView.columnGap / 2)
        #expect(try #require(addedRowInk.max()) > newColumnEnd - 2)
        #expect(try #require(addedRowInk.max()) <= newColumnEnd)
    }

    @Test func theGutterIsAsWideAsTheLargestNumberOnEitherSide() {
        func largestNumber(_ lines: [ProjectFileDiff.Line]) -> Int {
            let diff = ProjectFileDiff(lines: lines, isBinary: false, isTruncated: false)
            let shownText = ProjectFileDiffAttributedText.make(diff, font: .systemFont(ofSize: 12), colors: Self.colors)
            return ProjectFileDiffLineNumberGutter(diff: diff, shownText: shownText, colors: Self.colors).largestNumber
        }

        #expect(largestNumber([.hunk("@@ -99,2 +9,0 @@"), .removed("a"), .removed("b")]) == 100)
        #expect(largestNumber([.hunk("@@ -9,0 +99,2 @@"), .added("a"), .added("b")]) == 100)
    }
}
