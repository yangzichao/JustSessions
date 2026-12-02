import Foundation
import SyntaxTint
import Testing

@testable import JustSessions

struct ProjectFileDiffSyntaxTokensTests {
    private func diff(_ lines: [ProjectFileDiff.Line]) -> ProjectFileDiff {
        ProjectFileDiff(lines: lines, isBinary: false, isTruncated: false)
    }

    private func coloredWords(in diff: ProjectFileDiff) -> [[String]] {
        diff.lines.indices.map { lineIndex in
            let lineText = (diff.lines[lineIndex].codeText ?? "") as NSString
            return diff.textTokens(ofLine: lineIndex).map { "\($0.kind.rawValue) \(lineText.substring(with: $0.range))" }
        }
    }

    @Test func removedLinesTakeTheOldFilesTokensAndContextAndAddedLinesTheNewFiles() {
        let colored = diff([
            .hunk("@@ -3,3 +3,3 @@"),
            .context("/* start"),
            .removed("old */ var"),
            .added("new */ let"),
        ]).withSyntaxTokens(forFileAt: "Sources/App/Model.swift")

        #expect(
            coloredWords(in: colored) == [
                [], ["comment /* start"], ["comment old */", "keyword var"], ["comment new */", "keyword let"],
            ])
    }

    @Test func contextLinesTakeTheNewFilesTokensWhereTheFilesDisagree() {
        let colored = diff([
            .hunk("@@ -1,2 +1,2 @@"),
            .removed("/* old"),
            .added("let a = 1"),
            .context("b */ let c = 2"),
        ]).withSyntaxTokens(forFileAt: "a.swift")

        #expect(coloredWords(in: colored) == [[], ["comment /* old"], ["keyword let", "number 1"], ["keyword let", "number 2"]])
    }

    @Test func eachHunkStartsWithNothingOpen() {
        let colored = diff([
            .hunk("@@ -1,1 +1,1 @@"),
            .added("/* open"),
            .hunk("@@ -9,1 +9,1 @@"),
            .context("let x = 1"),
        ]).withSyntaxTokens(forFileAt: "a.swift")

        #expect(coloredWords(in: colored) == [[], ["comment /* open"], [], ["keyword let", "number 1"]])
    }

    @Test func notesBetweenLinesNeitherTakeTokensNorBreakTheSide() {
        let colored = diff([
            .hunk("@@ -1,2 +1,2 @@"),
            .removed("/* a"),
            .note(#"\ No newline at end of file"#),
            .removed("b */ let"),
        ]).withSyntaxTokens(forFileAt: "a.swift")

        #expect(coloredWords(in: colored) == [[], ["comment /* a"], [], ["comment b */", "keyword let"]])
    }

    @Test func rangesCountUTF16AfterCharactersOutsideTheBasicPlane() {
        let colored = diff([
            .hunk("@@ -1,1 +1,2 @@"),
            .context(#"let party = "🎉🎉""#),
            .added("let n = 1"),
        ]).withSyntaxTokens(forFileAt: "a.swift")

        #expect(coloredWords(in: colored) == [[], ["keyword let", #"string "🎉🎉""#], ["keyword let", "number 1"]])
    }

    @Test(arguments: ["notes.txt", "README", "LICENSE"])
    func fileInNoKnownLanguageKeepsItsLinesUncolored(path: String) {
        let plain = diff([.hunk("@@ -1,1 +1,1 @@"), .removed("let a = 1"), .added("let b = 2")])

        #expect(plain.withSyntaxTokens(forFileAt: path) == plain)
    }

    @Test func scriptWithoutAnExtensionIsFoundByTheNewFilesFirstLine() {
        let colored = diff([.hunk("@@ -0,0 +1,2 @@"), .added("#!/bin/sh"), .added("echo $HOME")])
            .withSyntaxTokens(forFileAt: "Scripts/build")

        #expect(coloredWords(in: colored).last == ["variable $HOME"])
    }

    @Test func deletedScriptWithoutAnExtensionIsFoundByTheOldFilesFirstLine() {
        let colored = diff([.hunk("@@ -1,2 +0,0 @@"), .removed("#!/bin/sh"), .removed("echo $HOME")])
            .withSyntaxTokens(forFileAt: "Scripts/build")

        #expect(coloredWords(in: colored).last == ["variable $HOME"])
    }

    @Test func hashBangLineOutsideTheFilesFirstLineIsNotTheFilesLanguage() {
        let plain = diff([.hunk("@@ -5,2 +5,2 @@"), .context("#!/bin/sh"), .added("echo $HOME")])

        #expect(plain.withSyntaxTokens(forFileAt: "Scripts/build") == plain)
    }
}
