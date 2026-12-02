import Foundation
import SyntaxTint
import Testing

@testable import JustSessions

struct ProjectFileCodeLoadingTests {
    private func content(ofFileNamed name: String, text: String, byteCount: Int64? = nil) throws -> ProjectFilePreviewContent {
        let copies = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: copies) }
        let file = ProjectFileReference(host: .ssh("devbox"), path: "/home/me/api/\(name)", projectPath: "/home/me/api")
        return try ProjectFilePreviewLoader.content(of: file, copiesFolder: copies) { _, _ in
            ProjectFileBytes(data: Data(text.utf8), byteCount: byteCount ?? Int64(text.utf8.count))
        }
    }

    private func coloredText(_ code: ProjectFileCode) -> [String] {
        code.tokens.map { "\($0.kind) \((code.text as NSString).substring(with: $0.range))" }
    }

    @Test func aSourceFileIsColoredAsItsExtensionsLanguage() throws {
        let content = try content(ofFileNamed: "main.swift", text: "let answer = 42 // why\n")

        guard case .code(let code, isTruncated: false) = content else {
            Issue.record("Expected whole code, got \(content)")
            return
        }
        #expect(code.text == "let answer = 42 // why\n")
        #expect(coloredText(code) == ["keyword let", "number 42", "comment // why"])
    }

    @Test func aScriptWithoutAnExtensionIsColoredByItsShebangLine() throws {
        let content = try content(ofFileNamed: "deploy", text: "#!/usr/bin/env bash\necho $HOME\n")

        guard case .code(let code, _) = content else {
            Issue.record("Expected code, got \(content)")
            return
        }
        #expect(coloredText(code).contains("variable $HOME"))
    }

    @Test func textInNoKnownLanguageStaysPlain() throws {
        #expect(try content(ofFileNamed: "notes.txt", text: "let answer = 42\n") == .text("let answer = 42\n", isTruncated: false))
    }

    @Test func codePastTheLimitIsColoredAndSaysItIsTruncated() throws {
        let content = try content(ofFileNamed: "big.json", text: "{\"name\": \"unfinish", byteCount: 5_000_000)

        guard case .code(let code, isTruncated: true) = content else {
            Issue.record("Expected truncated code, got \(content)")
            return
        }
        #expect(coloredText(code) == ["key \"name\"", "string \"unfinish"])
    }
}
