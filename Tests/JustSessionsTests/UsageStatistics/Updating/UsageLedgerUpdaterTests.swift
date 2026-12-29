import Foundation
import Testing

@testable import JustSessions

struct UsageLedgerUpdaterTests {
    private struct Workspace {
        let temporary: TemporaryUsageLedger
        let readSources = LockedValue<[String]>([])
        var updater: UsageLedgerUpdater

        init() throws {
            temporary = try TemporaryUsageLedger()
            updater = UsageLedgerUpdater(ledger: temporary.ledger)
            updater.reader = { [readSources] source, position in
                readSources.update { $0.append(source.sessionID) }
                return try UsageSourceReader.read(source, from: position)
            }
        }

        func write(_ sessionID: String, _ lines: String...) throws -> Conversation {
            let file = temporary.folder.appendingPathComponent("\(sessionID).jsonl")
            try Data(lines.joined().utf8).write(to: file)
            return .fixture(sessionID: sessionID, sourceFile: file)
        }

        func sourcesReadUpdating(with conversations: [Conversation]) async throws -> [String] {
            readSources.update { $0 = [] }
            try await updater.update(with: conversations) { _ in }
            return readSources.value.sorted()
        }

        func outputTokens() async throws -> Int64 {
            try await temporary.sums().values.reduce(0) { $0 + $1.tokens.output }
        }
    }

    @Test func onlyWhatWasAddedIsRead() async throws {
        let workspace = try Workspace()
        defer { workspace.temporary.remove() }
        let unchanged = try workspace.write("unchanged", ClaudeUsageLine.reply("msg_1", output: 1))
        let growing = try workspace.write("growing", ClaudeUsageLine.reply("msg_2", output: 2))
        #expect(try await workspace.sourcesReadUpdating(with: [unchanged, growing]) == ["growing", "unchanged"])
        #expect(try await workspace.sourcesReadUpdating(with: [unchanged, growing]) == [])

        try growing.sourceFile.append(ClaudeUsageLine.reply("msg_3", output: 4))

        #expect(try await workspace.sourcesReadUpdating(with: [unchanged, growing]) == ["growing"])
        #expect(try await workspace.outputTokens() == 7)
    }

    @Test func aDeletedSessionStaysCounted() async throws {
        let workspace = try Workspace()
        defer { workspace.temporary.remove() }
        let deleted = try workspace.write("deleted", ClaudeUsageLine.reply("msg_1", output: 1))
        _ = try await workspace.sourcesReadUpdating(with: [deleted])
        try FileManager.default.removeItem(at: deleted.sourceFile)

        _ = try await workspace.sourcesReadUpdating(with: [])

        #expect(try await workspace.outputTokens() == 1)
    }

    @Test func anUnreadableFileHoldsNothingUpAndIsReadTheNextTime() async throws {
        var workspace = try Workspace()
        defer { workspace.temporary.remove() }
        let conversations = [
            try workspace.write("bad", ClaudeUsageLine.reply("msg_1", output: 1)),
            try workspace.write("good", ClaudeUsageLine.reply("msg_2", output: 2)),
        ]
        let reader = workspace.updater.reader
        workspace.updater.reader = { source, position in
            if source.sessionID == "bad" { throw CocoaError(.fileReadNoPermission) }
            return try reader(source, position)
        }
        _ = try await workspace.sourcesReadUpdating(with: conversations)
        #expect(try await workspace.outputTokens() == 2)

        workspace.updater.reader = reader

        #expect(try await workspace.sourcesReadUpdating(with: conversations) == ["bad"])
        #expect(try await workspace.outputTokens() == 3)
    }

    @Test func aForksCopiesAreCountedForTheOlderSession() async throws {
        let workspace = try Workspace()
        defer { workspace.temporary.remove() }
        let shared = ClaudeUsageLine.reply("msg_1", output: 1)
        let original = try workspace.write("original", shared)
        let fork = try workspace.write("fork", shared, ClaudeUsageLine.reply("msg_2", output: 2))
        for (conversation, createdAt) in [(original, 1_000.0), (fork, 2_000.0)] {
            try FileManager.default.setAttributes(
                [.creationDate: Date(timeIntervalSince1970: createdAt)], ofItemAtPath: conversation.sourceFile.path)
        }

        _ = try await workspace.sourcesReadUpdating(with: [fork, original])

        #expect(try await workspace.temporary.sums().mapValues(\.tokens.output) == [original.id: 1, fork.id: 2])
    }

    @Test func manySessionsAreAllCountedAndProgressEndsAtTheirNumber() async throws {
        let workspace = try Workspace()
        defer { workspace.temporary.remove() }
        let conversations = try (0..<300).map { try workspace.write("s\($0)", ClaudeUsageLine.reply("msg_\($0)", output: 1)) }
        let progress = LockedValue<[UsageUpdateProgress]>([])

        try await workspace.updater.update(with: conversations) { update in progress.update { $0.append(update) } }

        #expect(try await workspace.outputTokens() == 300)
        #expect(progress.value.last == UsageUpdateProgress(readCount: 300, totalCount: 300))
    }

    @Test func everyRolloutOfACodexThreadAndArchivedThreadsAreRead() async throws {
        let workspace = try Workspace()
        defer { workspace.temporary.remove() }
        let home = try CodexThreadHome()
        defer { home.remove() }
        let first = try home.startThread([.user("Fix"), .usageRecord("resp_1", model: "gpt-6-sol", input: 5, output: 1)])
        let reverted = try home.revert(first, to: 2, then: [.usageRecord("resp_2", model: "gpt-6-sol", input: 5, output: 2)])
        let archived = try home.archive(
            home.startThread([.user("Old"), .usageRecord("resp_3", model: "gpt-6-sol", input: 5, output: 4)]))

        _ = try await workspace.sourcesReadUpdating(with: home.adapter.discover())

        let sums = try await workspace.temporary.sums().mapValues(\.tokens.output)
        #expect(
            sums == [
                Conversation.id(provider: .codex, sessionID: reverted.threadID, host: .thisMac): 3,
                Conversation.id(provider: .codex, sessionID: archived.threadID, host: .thisMac): 4,
            ])
    }
}
