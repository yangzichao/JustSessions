import Foundation
import Testing

@testable import JustSessions

struct CodexBrokenLineageTests {
    enum Damage: CaseIterable {
        case parentIsGone, parentIsCutShort, compressedParentIsCutShort, compressedParentIsDamaged, forkPointIsInsideALine
    }

    @Test(arguments: Damage.allCases)
    func whatCannotBeReadIsLeftOut(damage: Damage) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        var parent = try home.startThread([.user("From the parent"), .assistant("Parent's answer")])
        let fork = try home.fork(
            parent, after: 3, then: [.user("From the fork")],
            endByteOffset: damage == .forkPointIsInsideALine ? parent.base(after: 3).byteOffset - 5 : nil)
        switch damage {
        case .parentIsGone:
            try FileManager.default.removeItem(at: parent.file)
        case .parentIsCutShort:
            try Data(try Data(contentsOf: parent.file).dropLast(40)).write(to: parent.file)
        case .compressedParentIsCutShort, .compressedParentIsDamaged:
            parent = try home.compress(parent)
            let compressed = try Data(contentsOf: parent.file)
            try (damage == .compressedParentIsDamaged ? Data("damaged".utf8) : Data(compressed.dropLast(30))).write(to: parent.file)
        case .forkPointIsInsideALine:
            break
        }

        let conversation = try #require(try home.listed(fork))

        #expect(try await TranscriptLoader.load(conversation).entries.map(\.content) == [.userMessage("From the fork")])
        #expect(try await SessionMessageTextReader.read(conversation).entries.flatMap(\.segments) == ["From the fork"])
        #expect(conversation.suggestedTitle.hasPrefix("From the"))
    }

    @Test func rolloutsThatNameEachOtherAreReadOnce() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let first = try home.startThread([.user("First")])
        let second = try home.fork(first, after: 2, then: [.user("Second")])
        let secondText = try String(contentsOf: second.file, encoding: .utf8)
        try secondText.replacingOccurrences(of: #""thread_id":"\#(first.threadID)""#, with: #""thread_id":"\#(second.threadID)""#)
            .write(to: second.file, atomically: true, encoding: .utf8)

        let directory = CodexRolloutDirectory(codexDirectory: home.codexDirectory, checkCancellation: {})
        let base = try #require(CodexRolloutHead(file: second.file)?.historyBase)

        #expect(CodexRolloutLineage.ancestors(before: base, in: directory).count == 1)
        #expect(try home.listed(second) != nil)
    }

    @Test(arguments: [false, true])
    func aSessionWhoseOwnCompressedFileIsDamagedSaysSo(startIsReadable: Bool) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let lines = (0..<4_000).map { CodexThreadLine.user("Message \($0) \(UUID().uuidString)") }
        let rollout = try home.compress(home.startThread(lines))
        let conversation = try #require(try home.listed(rollout))
        let compressed = try Data(contentsOf: rollout.file)
        try (startIsReadable ? Data(compressed.dropLast(compressed.count / 3)) : Data("damaged".utf8)).write(to: rollout.file)

        await #expect(throws: ZstandardDecodingError.damaged) { try await TranscriptLoader.load(conversation) }
        await #expect(throws: ZstandardDecodingError.damaged) {
            try await TranscriptPageSource(file: conversation.sourceFile, provider: .codex).read(.latest)
        }
        #expect((try home.listed(rollout) != nil) == startIsReadable)
    }
}
