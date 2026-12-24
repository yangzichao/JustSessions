import Foundation
import Testing

@testable import JustSessions

struct ToolCallSummaryPropertyTests {
    private static let pieces =
        [
            "a", "Z", "é", "e\u{301}", "\u{301}", "修", "👩‍👩‍👧", "\0", "\u{B}", "\u{C}", "\u{1B}", "\u{1F}", "\u{7F}", "\r\n", "\n", "\r", " ",
            "\t", "word ",
            "\u{85}", "\u{A0}", "\u{1680}", "\u{180E}", "\u{2000}", "\u{200B}", "\u{200D}", "\u{2028}", "\u{2029}", "\u{202F}", "\u{205F}",
            "\u{3000}",
            "\u{FEFF}",
        ]

    @Test func theShownLineIsTheOneSplittingTheWholeTextGives() {
        var generator = SeededRandomNumberGenerator(seed: 0x7001)
        for _ in 0..<20_000 {
            let text = (0..<Int.random(in: 0...12, using: &generator)).map { _ in Self.pieces.randomElement(using: &generator)! }.joined()
            expectSameLine(text)
        }
    }

    @Test func longLinesAreCutAtTheSameCharacter() {
        for length in 0...400 {
            expectSameLine(String(repeating: "x", count: length))
            expectSameLine(String(repeating: "e\u{301}", count: length) + "\nnext")
        }
    }

    private func expectSameLine(_ text: String) {
        #expect(
            ToolCallSummary.summary(toolName: "Tool", freeformInput: text) == Self.lineFromSplittingAllOf(text),
            "\(text.debugDescription)")
    }

    private static func lineFromSplittingAllOf(_ detail: String) -> String {
        let lines = detail.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }
        guard let line = lines.first(where: { !$0.isEmpty }) else { return "Tool" }
        let text = "Tool · \(line)"
        return text.count > ToolCallSummary.maximumLength ? String(text.prefix(ToolCallSummary.maximumLength)) + "…" : text
    }
}
