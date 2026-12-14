import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct CodeLineNumberGutterTests {
    private static let longLine = "let value = compute() // a comment long enough to wrap in a narrow preview, and then some more"

    @Test func eachLineIsNumberedOnItsFirstRowAndNotWhereItWraps() async throws {
        let code = "short\n\(Self.longLine)\nend\n"
        let fixture = LineNumberGutterFixture(ProjectFileTextPreview(text: code))
        defer { fixture.close() }
        try await fixture.settle()

        let rows = fixture.shownRows
        #expect(rows.map(\.lineIndex).prefix(3) == [0, 1, 1])
        #expect(rows.first { $0.lineIndex == 2 }?.numbers == [3])
        #expect(rows.map(\.numbers).prefix(3) == [[1], [2], []])
        #expect(rows.count >= 4)
        #expect(fixture.textView?.string == code)
    }

    @Test func theRowsFollowTheTextAsItScrollsAndRewraps() async throws {
        let code = (1...200).map { "line \($0)" }.joined(separator: "\n")
        let fixture = LineNumberGutterFixture(ProjectFileTextPreview(text: code))
        defer { fixture.close() }
        try await fixture.settle()
        let textView = try #require(fixture.textView)
        #expect(!fixture.rulerWaitsToRedraw)

        try fixture.scroll(toY: 1_000)
        #expect(fixture.rulerWaitsToRedraw)
        try await fixture.settle()
        let firstShownLine = try #require(fixture.shownRows.first?.lineIndex)
        #expect(firstShownLine > 20)
        #expect(fixture.shownRows.first?.numbers == [firstShownLine + 1])
        #expect(!fixture.rulerWaitsToRedraw)

        textView.setFrameSize(NSSize(width: textView.frame.width - 40, height: textView.frame.height))
        #expect(fixture.rulerWaitsToRedraw)
    }

    @Test func theGutterWidensForEachDigitOfTheLastLinesNumber() async throws {
        func columnWidth(lineCount: Int) async throws -> CGFloat {
            let fixture = LineNumberGutterFixture(ProjectFileTextPreview(text: String(repeating: "x\n", count: lineCount)))
            defer { fixture.close() }
            try await fixture.settle()
            let ruler = try #require(fixture.ruler)
            #expect(
                ruler.frame.width
                    == LineNumberRulerView.leadingPadding + ruler.columnWidth + LineNumberRulerView.trailingPadding)
            return ruler.columnWidth
        }

        let oneDigit = try await columnWidth(lineCount: 9)
        let twoDigits = try await columnWidth(lineCount: 10)
        let fiveDigits = try await columnWidth(lineCount: 10_000)

        #expect(oneDigit > 0)
        #expect(oneDigit < twoDigits && twoDigits < fiveDigits)
        #expect(abs(twoDigits / 2 - oneDigit) <= 1)
        #expect(abs(fiveDigits / 5 - oneDigit) <= 1)
    }

    @Test func theNumbersDrawInTheThemesLineNumberColorOnlyOnALinesFirstRow() async throws {
        let theme = ResolvedAppTheme(.justSessions)
        let code = "8\n\(Self.longLine)\n"
        let fixture = LineNumberGutterFixture(
            ProjectFileTextPreview(text: code).environment(\.appTheme, theme).environment(\.colorScheme, .light))
        defer { fixture.close() }
        try await fixture.settle()
        let ruler = try #require(fixture.ruler)
        let rows = fixture.shownRows
        let numberColumn = (LineNumberRulerView.leadingPadding + 1)...(LineNumberRulerView.leadingPadding + ruler.columnWidth - 1)
        let rulerColor = try fixture.rulerColors()
        func inkedPixels(inRow row: LineNumberGutterRow) -> [NSColor] {
            var colors: [NSColor] = []
            for x in stride(from: numberColumn.lowerBound, through: numberColumn.upperBound, by: 0.5) {
                for y in stride(from: row.frame.minY + 1, to: row.frame.maxY - 1, by: 0.5) {
                    if let color = rulerColor(CGPoint(x: x, y: y)), color.alphaComponent > 0.5 {
                        colors.append(color)
                    }
                }
            }
            return colors
        }
        let lineNumberColor = try #require(
            NSColor(hexValue: theme.colors(isDark: false).lineNumberText).usingColorSpace(.sRGB))

        let firstRowInk = inkedPixels(inRow: rows[1])
        #expect(!firstRowInk.isEmpty)
        let darkestInk = try #require(firstRowInk.min { $0.brightnessComponent < $1.brightnessComponent })
        #expect(abs(darkestInk.redComponent - lineNumberColor.redComponent) < 0.08)
        #expect(abs(darkestInk.greenComponent - lineNumberColor.greenComponent) < 0.08)
        #expect(abs(darkestInk.blueComponent - lineNumberColor.blueComponent) < 0.08)
        #expect(inkedPixels(inRow: rows[2]).isEmpty)
    }

    @Test func anotherThemeRedrawsTheNumbersInItsColorWhereTheGutterKeepsItsWidth() async throws {
        let fixture = LineNumberGutterFixture(ProjectFileTextPreview(text: "a\nb\n"))
        defer { fixture.close() }
        try await fixture.settle()
        let ruler = try #require(fixture.ruler)
        let font = try #require(fixture.textView?.font)
        let thickness = ruler.ruleThickness
        #expect(!fixture.rulerWaitsToRedraw)

        ruler.show(CodeLineNumbers(text: "c\nd\n"), font: font, textColor: .systemRed)

        #expect(ruler.ruleThickness == thickness)
        #expect(fixture.rulerWaitsToRedraw)
    }

    @Test func theGutterDrawsNoNumberAboveTheText() async throws {
        let fixture = LineNumberGutterFixture(
            VStack(spacing: 0) {
                Color.white.frame(height: 80)
                ProjectFileTextPreview(text: (1...500).map { "line \($0)" }.joined(separator: "\n"))
            }, width: 400, height: 400)
        defer { fixture.close() }
        try await fixture.settle()
        try fixture.scroll(toY: 4_000)
        try #require(fixture.ruler).setNeedsDisplay(CGRect(x: 0, y: -80, width: 100, height: 400))
        let rulerWidth = try #require(fixture.ruler).bounds.width
        let rulerColor = try fixture.rulerColors()

        for y in stride(from: CGFloat(-70), to: -4, by: 1) {
            for x in stride(from: CGFloat(1), to: rulerWidth, by: 1) {
                #expect(rulerColor(CGPoint(x: x, y: y))?.brightnessComponent ?? 0 > 0.99, "x \(x) y \(y)")
            }
        }
    }
}
