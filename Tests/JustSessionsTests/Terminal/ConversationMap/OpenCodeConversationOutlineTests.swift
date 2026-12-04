import Foundation
import Testing

@testable import JustSessions

struct OpenCodeConversationOutlineTests {
    @Test func appendsAndMutableTailDecodeOnlyTheTailButEarlierEditsRebuild() throws {
        let fixture = try OpenCodeTranscriptReaderFixture()
        defer { fixture.remove() }
        let database = fixture.database
        let sessionID = "ses_prefix_proof"
        try database.addSession(sessionID)
        try database.addUserPrompts(
            (0..<600).map {
                $0 == 100 ? String(repeating: "Café 🧪 ", count: 20_000) : "Original message \($0)"
            }, session: sessionID)
        let conversation = Conversation.fixture(provider: .opencode, sessionID: sessionID, sourceFile: database.file)
        let empty = ConversationOutline(blocks: [])
        let initial = try OpenCodeConversationOutline.read(conversation, extending: empty, prefix: nil)
        #expect(initial.decodedRecordCount == 600)

        try database.addAssistantReply("msg_z", session: sessionID, createdAt: 601, text: "First version of final reply")
        let appended = try OpenCodeConversationOutline.read(conversation, extending: initial.outline, prefix: initial.prefix)
        #expect(appended.decodedRecordCount == 2)
        #expect(appended.outline == (try OpenCodeConversationOutline.read(conversation, extending: empty, prefix: nil)).outline)

        try database.execute(
            "UPDATE part SET data = ? WHERE message_id = ?", [#"{"type":"text","text":"Completely rewritten final reply"}"#, "msg_z"])
        let streamed = try OpenCodeConversationOutline.read(conversation, extending: appended.outline, prefix: appended.prefix)
        #expect(streamed.decodedRecordCount == 1)
        #expect(streamed.outline.blocks.last?.snippet == "Completely rewritten final reply")

        try database.execute(
            "UPDATE part SET data = ? WHERE message_id = ?", [#"{"type":"text","text":"Rewritten earlier message"}"#, "msg_000050"])
        let rewritten = try OpenCodeConversationOutline.read(conversation, extending: streamed.outline, prefix: streamed.prefix)
        #expect(rewritten.decodedRecordCount == 601)
        #expect(rewritten.outline == (try OpenCodeConversationOutline.read(conversation, extending: empty, prefix: nil)).outline)

        try database.execute("DELETE FROM part WHERE message_id = 'msg_z'; DELETE FROM message WHERE id = 'msg_z'")
        let removedTail = try OpenCodeConversationOutline.read(conversation, extending: rewritten.outline, prefix: rewritten.prefix)
        #expect(removedTail.outline.blocks.count == 600)
        #expect(removedTail.outline == (try OpenCodeConversationOutline.read(conversation, extending: empty, prefix: nil)).outline)
    }

    @Test func anOpenCode2SessionReusesItsPrefixUntilAnEarlierMessageChanges() throws {
        let fixture = try OpenCodeSessionV2ReaderFixture()
        defer { fixture.remove() }
        let database = fixture.database
        let sessionID = "ses_prefix_proof"
        try database.addSession(sessionID)
        for index in 0..<40 {
            try database.addUserPrompt("msg_\(index)", session: sessionID, seq: Int64(index * 3), text: "Message \(index)")
        }
        try database.addMessage("msg_idle", session: sessionID, type: "idle", seq: 200, data: ["outcome": "succeeded"])
        let conversation = Conversation.fixture(provider: .opencode, sessionID: sessionID, sourceFile: database.file)
        let empty = ConversationOutline(blocks: [])
        let initial = try OpenCodeConversationOutline.read(conversation, extending: empty, prefix: nil)
        #expect(initial.decodedRecordCount == 40)

        try database.addAssistantReply(
            "msg_reply", session: sessionID, seq: 201, content: [OpenCodeSessionV2DatabaseFixture.text("First version of the reply")])
        let appended = try OpenCodeConversationOutline.read(conversation, extending: initial.outline, prefix: initial.prefix)
        #expect(appended.decodedRecordCount == 2)
        #expect(appended.outline == (try OpenCodeConversationOutline.read(conversation, extending: empty, prefix: nil)).outline)

        try database.rows.execute(
            "UPDATE session_part SET data = ? WHERE message_id = ?", [#"{"type":"text","text":"Rewritten reply"}"#, "msg_reply"])
        let streamed = try OpenCodeConversationOutline.read(conversation, extending: appended.outline, prefix: appended.prefix)
        #expect(streamed.decodedRecordCount == 1)
        #expect(streamed.outline.blocks.last?.snippet == "Rewritten reply")

        try database.rows.execute(
            "UPDATE session_message SET data = ? WHERE id = ?", [#"{"text":"Rewritten earlier message","files":[]}"#, "msg_5"])
        let rewritten = try OpenCodeConversationOutline.read(conversation, extending: streamed.outline, prefix: streamed.prefix)
        #expect(rewritten.decodedRecordCount == 41)
        #expect(rewritten.outline == (try OpenCodeConversationOutline.read(conversation, extending: empty, prefix: nil)).outline)
    }
}
