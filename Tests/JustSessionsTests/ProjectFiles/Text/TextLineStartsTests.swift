import Foundation
import Testing

@testable import JustSessions

struct TextLineStartsTests {
    @Test(arguments: [
        ("", [0]),
        ("a", [0]),
        ("a\n", [0]),
        ("a\nb", [0, 2]),
        ("a\n\nb\n", [0, 2, 3]),
        ("\n\n", [0, 1]),
        ("a\r\nb\r\n", [0, 3]),
        ("a\rb", [0]),
        ("😀\nb", [0, 3]),
    ])
    func eachLineStartsAfterALineFeedAndTheLastLineFeedEndsTheLastLine(text: String, lineStarts: [Int]) {
        #expect(TextLineStarts.utf16Offsets(in: text as NSString) == lineStarts)
    }

    @Test func anyTextsLineStartsAreWhereALineFeedEndsTheLineBeforeThem() {
        var generator = SeededRandomNumberGenerator(seed: 0x11E5)
        for _ in 0..<200 {
            let text = generator.string(of: ["a", "\n", "\r", "é", "😀"], lengthIn: 0...40_000) as NSString
            var expectedLineStarts = [0]
            for offset in 0..<text.length where text.character(at: offset) == 0x0A && offset + 1 < text.length {
                expectedLineStarts.append(offset + 1)
            }

            #expect(TextLineStarts.utf16Offsets(in: text) == expectedLineStarts)
        }
    }

    @Test func aLocationBelongsToTheLastLineStartingAtOrBeforeIt() {
        let lineStarts = [0, 4, 9]

        #expect(TextLineStarts.indexOfLine(containing: 0, lineStarts: lineStarts) == 0)
        #expect(TextLineStarts.indexOfLine(containing: 3, lineStarts: lineStarts) == 0)
        #expect(TextLineStarts.indexOfLine(containing: 4, lineStarts: lineStarts) == 1)
        #expect(TextLineStarts.indexOfLine(containing: 8, lineStarts: lineStarts) == 1)
        #expect(TextLineStarts.indexOfLine(containing: 9, lineStarts: lineStarts) == 2)
        #expect(TextLineStarts.indexOfLine(containing: 50, lineStarts: lineStarts) == 2)
    }
}
