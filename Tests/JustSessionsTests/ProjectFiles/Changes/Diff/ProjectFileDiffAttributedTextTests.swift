import AppKit
import SyntaxTint
import Testing

@testable import JustSessions

struct ProjectFileDiffAttributedTextTests {
    private let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
    private let colors = ProjectFileDiffColors(theme: ResolvedAppTheme(.justSessions), isDark: false)
    private let keywordAtStart = [SyntaxToken(kind: .keyword, range: NSRange(location: 0, length: 3))]

    private func foregroundColor(in text: NSAttributedString, at location: Int) -> NSColor? {
        text.attribute(.foregroundColor, at: location, effectiveRange: nil) as? NSColor
    }

    private func background(in text: NSAttributedString, at location: Int) -> NSColor? {
        text.attribute(ProjectFileDiffLineBackground.attributeKey, at: location, effectiveRange: nil) as? NSColor
    }

    @Test func tokensColorTheirWordsAfterTheLinesSign() {
        let diff = ProjectFileDiff(
            lines: [.hunk("@@ -1 +1 @@"), .removed("var a"), .added("let a")], isBinary: false, isTruncated: false,
            lineTextTokens: [[], keywordAtStart, keywordAtStart])

        let text = ProjectFileDiffAttributedText.make(diff, font: font, colors: colors)
        let source = text.string as NSString
        let removedLine = source.range(of: "-var a").location
        let addedLine = source.range(of: "+let a").location

        #expect(text.string == "@@ -1 +1 @@\n-var a\n+let a\n")
        for lineStart in [removedLine, addedLine] {
            #expect(foregroundColor(in: text, at: lineStart) == .labelColor)
            #expect(foregroundColor(in: text, at: lineStart + 1) == colors.syntax.color(for: .keyword))
            #expect(foregroundColor(in: text, at: lineStart + 3) == colors.syntax.color(for: .keyword))
            #expect(foregroundColor(in: text, at: lineStart + 4) == .labelColor)
            #expect(text.attribute(.font, at: lineStart + 1, effectiveRange: nil) as? NSFont == font)
        }
    }

    @Test func eachLineTakesItsKindsBackgroundAndTextColor() {
        let diff = ProjectFileDiff(
            lines: [.hunk("@@ -1 +1 @@"), .added("a"), .removed("b"), .context("c"), .note(#"\ No newline at end of file"#)],
            isBinary: false, isTruncated: false)

        let text = ProjectFileDiffAttributedText.make(diff, font: font, colors: colors)
        let source = text.string as NSString
        func lineStart(_ line: String) -> Int { source.range(of: line).location }

        #expect(text.string == "@@ -1 +1 @@\n+a\n-b\n c\n\\ No newline at end of file\n")
        #expect(background(in: text, at: lineStart("@@")) == colors.hunkLineSurface)
        #expect(foregroundColor(in: text, at: lineStart("@@")) == colors.hunkText)
        #expect(background(in: text, at: lineStart("+a")) == colors.addedLineSurface)
        #expect(background(in: text, at: lineStart("-b")) == colors.removedLineSurface)
        #expect(background(in: text, at: lineStart(" c")) == nil)
        #expect(foregroundColor(in: text, at: lineStart(" c")) == .labelColor)
        #expect(background(in: text, at: lineStart(#"\ No"#)) == nil)
        #expect(foregroundColor(in: text, at: lineStart(#"\ No"#)) == colors.noteText)
    }
}
