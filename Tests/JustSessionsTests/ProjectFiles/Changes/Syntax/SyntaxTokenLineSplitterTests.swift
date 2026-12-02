import Foundation
import SyntaxTint
import Testing

@testable import JustSessions

struct SyntaxTokenLineSplitterTests {
    private func coloredWords(of lineTexts: [String]) -> [[String]] {
        let tokensByLine = SyntaxTokenLineSplitter.tokensByLine(of: lineTexts, in: .swift)
        return zip(lineTexts, tokensByLine).map { lineText, tokens in
            tokens.map { "\($0.kind.rawValue) \((lineText as NSString).substring(with: $0.range))" }
        }
    }

    @Test func tokenAcrossLinesSplitsAtEachLineEnd() {
        #expect(
            coloredWords(of: ["let a = /* one", "", "two", "three */ 2"]) == [
                ["keyword let", "comment /* one"], [], ["comment two"], ["comment three */", "number 2"],
            ])
    }

    @Test func noLinesHaveNoTokens() {
        #expect(SyntaxTokenLineSplitter.tokensByLine(of: [], in: .swift).isEmpty)
    }

    @Test func everyLineHasAList() {
        #expect(SyntaxTokenLineSplitter.tokensByLine(of: ["", "x", ""], in: .swift) == [[], [], []])
    }
}
