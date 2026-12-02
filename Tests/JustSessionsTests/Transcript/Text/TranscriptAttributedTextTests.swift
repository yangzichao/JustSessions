import AppKit
import SyntaxTint
import Testing

@testable import JustSessions

@MainActor
struct TranscriptAttributedTextTests {
    private static let source = try! AttributedString(
        markdown: "😀 cafe\u{301} **bold** then `code` and bold, [a link](https://example.com)",
        options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    )

    private static let syntaxColors = SyntaxTokenColors(theme: ResolvedAppTheme(.justSessions), isDark: false)

    private static func make(
        _ text: AttributedString = source, codeTokens: [SyntaxToken] = [], ranges: [NSRange] = [], selectedRange: NSRange? = nil
    ) -> NSAttributedString {
        TranscriptAttributedText.make(
            source: text, font: .systemFont(ofSize: 13), lineSpacing: 4,
            foreground: .black, link: .systemBlue, codeTokens: codeTokens, syntaxColors: syntaxColors,
            highlight: .systemYellow, selectedForeground: .white, ranges: ranges, selectedRange: selectedRange
        )
    }

    @Test func formatsEachRunOverItsOwnText() throws {
        let text = Self.make()
        let string = text.string as NSString
        let boldRange = string.range(of: "bold")
        let codeRange = string.range(of: "code")
        var boldFontRange = NSRange()
        var codeFontRange = NSRange()
        let boldFont = try #require(text.attribute(.font, at: boldRange.location, effectiveRange: &boldFontRange) as? NSFont)
        let codeFont = try #require(text.attribute(.font, at: codeRange.location, effectiveRange: &codeFontRange) as? NSFont)

        #expect(text.string == Self.source.plainText)
        #expect(boldFont.fontDescriptor.symbolicTraits.contains(.bold))
        #expect(boldFontRange == boldRange)
        #expect(codeFont.isFixedPitch)
        #expect(codeFontRange == codeRange)
        let linkRange = string.range(of: "a link")
        var linkColorRange = NSRange()
        #expect(text.attribute(.link, at: linkRange.location, effectiveRange: nil) as? URL == URL(string: "https://example.com"))
        #expect(text.attribute(.foregroundColor, at: linkRange.location, effectiveRange: &linkColorRange) as? NSColor == .systemBlue)
        #expect(linkColorRange == linkRange)
    }

    @Test func highlightsMatchesAndTheSelectedOne() {
        let ranges = TranscriptTextSearch.ranges(of: "bold", in: Self.source.plainText)
        let text = Self.make(ranges: ranges, selectedRange: ranges.last)

        #expect(ranges.count == 2)
        #expect(ranges.allSatisfy { text.attribute(.backgroundColor, at: $0.location, effectiveRange: nil) != nil })
        #expect(text.attribute(.foregroundColor, at: ranges[1].location, effectiveRange: nil) as? NSColor == .white)
        #expect(text.attribute(.foregroundColor, at: ranges[0].location, effectiveRange: nil) as? NSColor == .black)
    }

    @Test func codeTokensTakeTheirKindsColorUnderASelectedMatch() {
        let code = "let x = 1 // one"
        let codeText = code as NSString
        let oneRange = codeText.range(of: "one")
        let text = Self.make(
            AttributedString(code), codeTokens: SyntaxLanguage.swift.tokens(in: code), ranges: [oneRange], selectedRange: oneRange)

        #expect(text.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor == Self.syntaxColors.color(for: .keyword))
        #expect(text.attribute(.foregroundColor, at: codeText.range(of: "x").location, effectiveRange: nil) as? NSColor == .black)
        #expect(
            text.attribute(.foregroundColor, at: codeText.range(of: "1").location, effectiveRange: nil) as? NSColor
                == Self.syntaxColors.color(for: .number))
        #expect(
            text.attribute(.foregroundColor, at: codeText.range(of: "//").location, effectiveRange: nil) as? NSColor
                == Self.syntaxColors.color(for: .comment))
        #expect(text.attribute(.foregroundColor, at: oneRange.location, effectiveRange: nil) as? NSColor == .white)
    }

    @Test func codeTakesTheThemesLightOrDarkColors() {
        let code = "let x = 1"
        let theme = ResolvedAppTheme(.justSessions)
        let keywordColors = [false, true].map { isDark in
            TranscriptTextContent(
                source: AttributedString(code), style: TranscriptTextStyle(fontSize: 13, isMonospaced: true),
                colors: TranscriptTextColors(theme: theme, isDark: isDark), codeTokens: SyntaxLanguage.swift.tokens(in: code)
            )
            .attributedString().attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor
        }

        #expect(keywordColors == [false, true].map { SyntaxTokenColors(theme: theme, isDark: $0).color(for: .keyword) })
        #expect(keywordColors[0] != keywordColors[1])
    }
}
