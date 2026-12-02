import AppKit
import SyntaxTint
import Testing

@testable import JustSessions

struct ProjectFileCodeAttributedTextTests {
    private let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
    private let colors = ProjectFileSyntaxColors(theme: ResolvedAppTheme(.justSessions), isDark: false)

    private func foregroundColor(in text: NSAttributedString, at location: Int) -> NSColor? {
        text.attribute(.foregroundColor, at: location, effectiveRange: nil) as? NSColor
    }

    @Test func tokensTakeTheirKindsColorAndTheRestStaysTheLabelColor() {
        let tokens = [
            SyntaxToken(kind: .keyword, range: NSRange(location: 0, length: 3)),
            SyntaxToken(kind: .number, range: NSRange(location: 8, length: 1)),
        ]

        let text = ProjectFileCodeAttributedText.make("let x = 1", tokens: tokens, font: font, colors: colors)

        #expect(text.string == "let x = 1")
        #expect(foregroundColor(in: text, at: 0) == colors.color(for: .keyword))
        #expect(foregroundColor(in: text, at: 2) == colors.color(for: .keyword))
        #expect(foregroundColor(in: text, at: 4) == .labelColor)
        #expect(foregroundColor(in: text, at: 8) == colors.color(for: .number))
        #expect(text.attribute(.font, at: 4, effectiveRange: nil) as? NSFont == font)
        #expect(text.attribute(.font, at: 8, effectiveRange: nil) as? NSFont == font)
    }

    @Test func colorsLandOnTheirWordsAfterCharactersOutsideTheBasicPlane() {
        let source = "// 🎉 party\nlet x = \"é🎉\"\n"
        let text = ProjectFileCodeAttributedText.make(
            source, tokens: SyntaxLanguage.swift.tokens(in: source), font: font, colors: colors)
        let nsSource = source as NSString

        #expect(foregroundColor(in: text, at: nsSource.range(of: "party").location) == colors.color(for: .comment))
        #expect(foregroundColor(in: text, at: nsSource.range(of: "let").location) == colors.color(for: .keyword))
        #expect(foregroundColor(in: text, at: nsSource.range(of: "x =").location) == .labelColor)
        #expect(foregroundColor(in: text, at: nsSource.length - 2) == colors.color(for: .string))
    }

    @Test func everyKindHasAThemeColor() {
        for kind in SyntaxTokenKind.allCases {
            #expect(colors.color(for: kind) != .labelColor, "\(kind)")
        }
    }
}
