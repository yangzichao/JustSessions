import Foundation
import Testing

@testable import JustSessions

struct TranscriptMarkdownTextTests {
    private static let pieces = [
        "word", "Café ☕️ 修好了", "👩‍👩‍👧", " ", "  \n", "\n", "\n\n", "\r\n", "\t", "    ", "**bold**", "*", "_under_", "~~gone~~", "`code`", "`",
        "```\n", "```swift\n",
        "# ", "## ", "- ", "3. ", "> ", "---\n", "***\n", "===\n", "| a | b |\n|---|---|\n| **c** | |\n", "| ", "|---|\n",
        "[link](https://example.com)", "![image](a.png)",
        "<b>html</b>", "<!-- note -->", "&amp;", "&nbsp;", "\\*", "\\\n", "https://example.com", "[ref]: https://example.com\n", "[ref]",
        "^[extended](key: 1)", "- [ ] task\n",
        "\0", "\u{2028}", "\u{FFFC}", "[^1]", "[^1]: note\n", "$x$", "<https://example.com>",
    ]

    @Test func searchedTextIsTheTextOfTheShownBlocks() {
        var generator = SeededRandomNumberGenerator(seed: 0x3D0C)
        for _ in 0..<8_000 {
            let source = (0..<Int.random(in: 0...14, using: &generator)).map { _ in Self.pieces.randomElement(using: &generator)! }.joined()
            let shown = TranscriptMarkdownParser.blocks(from: source).flatMap(TranscriptSearchSegments.texts(in:))
            #expect(TranscriptMarkdownText.segments(of: source) == shown, "\(source.debugDescription)")
        }
    }
}
