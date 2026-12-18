import Foundation
import Testing

@testable import JustSessions

/// Antigravity leaves a conversation it has closed in WAL mode without its `-wal` and `-shm` files, which macOS's
/// SQLite can't open read-only; see `AntigravityDatabase.open`.
struct AntigravityClosedConversationTests {
    @Test func aClosedConversationIsListedAndReadWithoutWritingBesideIt() async throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let fixture = try AntigravitySessionFixture(configurationDirectory: root)
        try fixture.appendExecution(index: 0, endingAtStep: 0)
        try fixture.writeIndex()
        try AntigravitySessionFixture.closeInWALMode(fixture.databaseFile)
        try AntigravitySessionFixture.closeInWALMode(root.appendingPathComponent("conversation_summaries.db"))
        let filesBeforeReading = try Self.files(in: root)

        let conversation = try #require(AntigravityAdapter(configurationDirectory: root).discover().first)

        #expect(conversation.sessionID == fixture.sessionID)
        #expect(conversation.suggestedTitle == "Build fix")
        #expect(try await TranscriptLoader.load(conversation).entries.map(\.content) == [.userMessage("Fix the build")])
        let page = try await TranscriptPageSource(file: conversation.sourceFile, provider: .antigravity).read(.latest)
        #expect(page.entries.map(\.content) == [.userMessage("Fix the build")])
        #expect(AntigravityTurnStateReader.turnState(ofConversationDatabase: conversation.sourceFile) == .betweenTurns)
        #expect(try Self.files(in: root) == filesBeforeReading)
    }

    @Test func aClosedConversationIsDeleted() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let fixture = try AntigravitySessionFixture(configurationDirectory: root)
        try fixture.writeIndex()
        try AntigravitySessionFixture.closeInWALMode(fixture.databaseFile)
        try AntigravitySessionFixture.closeInWALMode(root.appendingPathComponent("conversation_summaries.db"))
        let trash = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: trash) }
        let deletion = AntigravityConversationDeletion(
            configurationDirectory: root,
            moveToTrash: { file in
                let destination = trash.appendingPathComponent(file.lastPathComponent)
                try FileManager.default.moveItem(at: file, to: destination)
                return destination
            })

        try deletion.delete(fixture.conversation)

        #expect(!FileManager.default.fileExists(atPath: fixture.databaseFile.path))
        #expect(try AntigravityAdapter(configurationDirectory: root).discover().isEmpty)
    }

    private static func files(in directory: URL) throws -> [String] {
        try FileManager.default.subpathsOfDirectory(atPath: directory.path).sorted()
    }
}
