import Testing

@testable import JustSessions

struct TerminalTitleScannerTests {
    @Test(arguments: ["0", "2"], ["\u{07}", "\u{1B}\\"])
    func aWindowTitleIsReadWithEitherCommandAndEitherEnding(command: String, ending: String) {
        var scanner = TerminalTitleScanner()
        #expect(scanner.titles(in: bytes("text\u{1B}]\(command);✳ 部署\(ending)more")) == ["✳ 部署"])
    }

    @Test func titlesComeInTheirOrder() {
        var scanner = TerminalTitleScanner()
        let output = "\u{1B}]0;first\u{07}text\u{1B}[1m\u{1B}]2;second\u{1B}\\\u{1B}]2;\u{07}\u{1B}]0;last\u{1B}]0;after it\u{07}"
        #expect(scanner.titles(in: bytes(output)) == ["first", "second", "", "last", "after it"])
    }

    @Test func aTitleSplitAnywhereAcrossReadsCounts() {
        let output = bytes("a\u{1B}]0;✳ 部署\u{1B}\\b")
        for splitIndex in output.indices {
            var scanner = TerminalTitleScanner()
            let titles = scanner.titles(in: output[..<splitIndex]) + scanner.titles(in: output[splitIndex...])
            #expect(titles == ["✳ 部署"], "split at \(splitIndex)")
        }
    }

    @Test func otherCommandsAndACancelledTitleAreNotTitles() {
        var scanner = TerminalTitleScanner()
        let output = [
            "\u{1B}]1;icon\u{07}", "\u{1B}]52;c;MA==\u{07}", "\u{1B}]20;x\u{07}", "\u{1B}]02;x\u{07}", "]0;no escape\u{07}",
            "\u{1B}[0;1m", "\u{1B}]0;cancelled\u{18}\u{07}", "\u{1B}]0;substituted\u{1A}\u{07}",
        ].joined()
        #expect(scanner.titles(in: bytes(output)).isEmpty)
    }

    @Test func aTitleTooLongForTheAppToReadIsSkippedAndTheNextOneCounts() {
        var scanner = TerminalTitleScanner()
        let longest = String(repeating: "a", count: TerminalTitleScanner.maximumTitleByteCount)
        #expect(scanner.titles(in: bytes("\u{1B}]0;\(longest)\u{07}")) == [longest])
        #expect(scanner.titles(in: bytes("\u{1B}]0;\(longest)a\u{07}\u{1B}]0;next\u{07}")) == ["next"])
    }

    private func bytes(_ text: String) -> ArraySlice<UInt8> {
        Array(text.utf8)[...]
    }
}
