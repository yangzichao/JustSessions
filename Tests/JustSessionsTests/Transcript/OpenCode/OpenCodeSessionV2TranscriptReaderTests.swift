import Foundation
import Testing

@testable import JustSessions

struct OpenCodeSessionV2TranscriptReaderTests {
    typealias Rows = OpenCodeSessionV2DatabaseFixture
    static let sessionID = "ses_session0001"

    @Test func showsPromptsRepliesAndToolCallsFromSessionPartsInTheirOrder() throws {
        let fixture = try OpenCodeSessionV2ReaderFixture()
        defer { fixture.remove() }
        let database = fixture.database
        try database.addSession(Self.sessionID)
        try database.addUserPrompt(
            "msg_a", session: Self.sessionID, seq: 4, text: "Read @notes.txt",
            files: [
                ["data": "c2VjcmV0", "mime": "text/plain", "name": "notes.txt", "source": ["type": "inline"], "mention": ["start": 5]],
                ["data": "c2VjcmV0", "mime": "image/png", "source": ["type": "inline"]],
                ["uri": "media:abc", "mime": "application/pdf", "name": "spec.pdf", "source": ["type": "inline"]],
            ])
        try database.addMessage("msg_b", session: Self.sessionID, type: "assistant", seq: 7, data: Rows.assistantData(content: []))
        try database.addPart(message: "msg_b", session: Self.sessionID, ordinal: 2, data: Rows.text("It says hello."))
        try database.addPart(message: "msg_b", session: Self.sessionID, ordinal: 0, data: ["type": "reasoning", "text": "Thinking"])
        try database.addPart(
            message: "msg_b", session: Self.sessionID, ordinal: 1, data: Rows.tool("shell", input: ["command": "cat notes.txt"]))

        let transcript = try fixture.read(Self.sessionID)

        #expect(
            transcript.entries.map(\.content) == [
                .userMessage("Read @notes.txt\n\n[Image]\n\n[File: spec.pdf]"),
                .toolCalls(["shell · cat notes.txt"]),
                .assistantMessage("It says hello."),
            ])
        #expect(transcript.entries.first?.timestamp == Date(timeIntervalSince1970: 1_796_000_000.004))
    }

    @Test func aMessageMigratedFrom1xKeepsItsContentInlineAfterAnyParts() throws {
        let fixture = try OpenCodeSessionV2ReaderFixture()
        defer { fixture.remove() }
        let database = fixture.database
        try database.addSession(Self.sessionID)
        try database.addUserPrompt("msg_a", session: Self.sessionID, seq: 0, text: "Run it")
        try database.addMessage(
            "msg_b", session: Self.sessionID, type: "assistant", seq: 1,
            data: Rows.assistantData(content: [
                Rows.tool("bash", input: ["command": "make"]), ["type": "reasoning", "text": "Hidden"], Rows.text("Built."),
            ]))
        try database.addPart(message: "msg_b", session: Self.sessionID, ordinal: 0, data: Rows.text("From a part."))

        #expect(
            try fixture.read(Self.sessionID).entries.map(\.content) == [
                .userMessage("Run it"), .assistantMessage("From a part."), .toolCalls(["bash · make"]), .assistantMessage("Built."),
            ])
    }

    @Test func followsSeqAndSkipsMessagesThePreviewDoesNotShow() throws {
        let fixture = try OpenCodeSessionV2ReaderFixture()
        defer { fixture.remove() }
        let database = fixture.database
        try database.addSession(Self.sessionID)
        try database.addSession("ses_other00001")
        try database.addAssistantReply("msg_a", session: Self.sessionID, seq: 9, content: [Rows.text("Third")])
        try database.addMessage("msg_b", session: Self.sessionID, type: "idle", seq: 10, data: ["outcome": "succeeded"])
        try database.addMessage("msg_c", session: Self.sessionID, type: "system", seq: 3, data: ["text": "The tools changed."])
        try database.addMessage("msg_d", session: Self.sessionID, type: "agent-switched", seq: 2, data: ["agent": "plan"])
        try database.addUserPrompt("msg_e", session: Self.sessionID, seq: 5, text: "Second")
        try database.addUserPrompt("msg_f", session: Self.sessionID, seq: 1, text: "First")
        try database.addUserPrompt("msg_g", session: "ses_other00001", seq: 1, text: "Another session")

        #expect(
            try fixture.read(Self.sessionID).entries.map(\.content) == [
                .userMessage("First"), .userMessage("Second"), .assistantMessage("Third"),
            ])
    }

    @Test func undoneMessagesAreReplacedByANoteFromTheMessageTheUndoStartsAt() throws {
        let fixture = try OpenCodeSessionV2ReaderFixture()
        defer { fixture.remove() }
        let database = fixture.database
        try database.addSession(Self.sessionID, revertMessageID: "msg_c")
        try database.addUserPrompt("msg_a", session: Self.sessionID, seq: 1, text: "Kept")
        try database.addAssistantReply("msg_b", session: Self.sessionID, seq: 2, content: [Rows.text("Kept reply")])
        try database.addMessage("msg_c", session: Self.sessionID, type: "system", seq: 3, data: ["text": "Undo starts here"])
        try database.addUserPrompt("msg_d", session: Self.sessionID, seq: 4, text: "Undone")
        try database.addAssistantReply("msg_e", session: Self.sessionID, seq: 5, content: [Rows.text("Also undone")])

        #expect(
            try fixture.read(Self.sessionID).entries.map(\.content) == [
                .userMessage("Kept"), .assistantMessage("Kept reply"), .note(OpenCodeTranscriptReader.undoneMessagesNoteText),
            ])
    }

    @Test func compactionShellCommandsAndFailedRepliesShowAsNotesAndToolCalls() throws {
        let fixture = try OpenCodeSessionV2ReaderFixture()
        defer { fixture.remove() }
        let database = fixture.database
        try database.addSession(Self.sessionID)
        try database.addUserPrompt("msg_a", session: Self.sessionID, seq: 1, text: "Before")
        try database.addMessage(
            "msg_b", session: Self.sessionID, type: "compaction", seq: 2,
            data: ["status": "completed", "reason": "manual", "summary": "secret-compaction-summary"])
        try database.addMessage(
            "msg_c", session: Self.sessionID, type: "shell", seq: 3,
            data: ["shellID": "sh_1", "command": "git status", "status": "exited", "output": "secret-shell-output"])
        try database.addMessage(
            "msg_d", session: Self.sessionID, type: "assistant", seq: 4,
            data: Rows.assistantData(content: [], error: ["type": "provider.error", "message": "Rate limited"]))
        try database.addMessage(
            "msg_e", session: Self.sessionID, type: "assistant", seq: 5,
            data: Rows.assistantData(content: [Rows.text("Partial")], error: ["type": "aborted", "message": "Aborted"]))
        try database.addMessage(
            "msg_f", session: Self.sessionID, type: "compaction", seq: 6,
            data: ["status": "failed", "reason": "auto", "error": ["type": "unknown", "message": ""]])

        #expect(
            try fixture.read(Self.sessionID).entries.map(\.content) == [
                .userMessage("Before"), .note(TranscriptBuilder.compactionNoteText), .toolCalls(["shell · git status"]),
                .note("Rate limited"), .assistantMessage("Partial"), .note(TranscriptBuilder.compactionNoteText), .note("unknown"),
            ])
    }

    @Test func readsAnOpenCode2DatabaseFromBeforeSessionPart() throws {
        let fixture = try OpenCodeSessionV2ReaderFixture(hasSessionPartTable: false)
        defer { fixture.remove() }
        let database = fixture.database
        try database.addSession(Self.sessionID)
        try database.addUserPrompt("msg_a", session: Self.sessionID, seq: 1, text: "Hello")
        try database.addMessage(
            "msg_b", session: Self.sessionID, type: "assistant", seq: 2, data: Rows.assistantData(content: [Rows.text("Hi there")]))

        #expect(try fixture.read(Self.sessionID).entries.map(\.content) == [.userMessage("Hello"), .assistantMessage("Hi there")])
        let page = try OpenCodeTranscriptPageSource.read(
            database.file, sessionID: Self.sessionID, request: .first, limits: TranscriptPageLimits())
        #expect(page.entries.map(\.content) == [.userMessage("Hello"), .assistantMessage("Hi there")])
    }

    @Test func pagesMatchTheWholeReadAndEndWithTheUndoNote() throws {
        let fixture = try OpenCodeSessionV2ReaderFixture()
        defer { fixture.remove() }
        let database = fixture.database
        try database.addSession(Self.sessionID, revertMessageID: "msg_9")
        for index in 0..<10 {
            if index.isMultiple(of: 2) {
                try database.addUserPrompt("msg_\(index)", session: Self.sessionID, seq: Int64(index), text: "Prompt \(index)")
            } else {
                try database.addAssistantReply(
                    "msg_\(index)", session: Self.sessionID, seq: Int64(index),
                    content: [Rows.tool("read", input: ["filePath": "/a/\(index)"]), Rows.text("Reply \(index)")])
            }
        }

        let page = try OpenCodeTranscriptPageSource.read(
            database.file, sessionID: Self.sessionID, request: .first, limits: TranscriptPageLimits())

        #expect(page.entries.map(\.content) == (try fixture.read(Self.sessionID)).entries.map(\.content))
        #expect(page.entries.last?.content == .note(OpenCodeTranscriptReader.undoneMessagesNoteText))
        #expect(page.records == 0..<10)
    }
}

struct OpenCodeSessionV2ReaderFixture {
    let root: URL
    let database: OpenCodeSessionV2DatabaseFixture

    init(hasSessionPartTable: Bool = true) throws {
        root = try makeTemporaryDirectory()
        database = try OpenCodeSessionV2DatabaseFixture(
            file: root.appendingPathComponent("opencode.db"), hasSessionPartTable: hasSessionPartTable)
    }

    func read(_ sessionID: String) throws -> TranscriptContent {
        try OpenCodeTranscriptReader().read(database.file, sessionID: sessionID)
    }

    func remove() {
        try? FileManager.default.removeItem(at: root)
    }
}
