import Foundation
import Testing

@testable import JustSessions

struct OpenCodeSessionV2DeletionTests {
    @Test func deletesAMigratedSessionWhoseOldRowsOpenCode2LeavesBehind() throws {
        let fixture = try OpenCodeDeletionFixture()
        defer { fixture.remove() }
        let host = try OpenCodeSessionV2DatabaseFixture(upgrading: fixture.database)
        let project = fixture.projectDirectory.path
        try host.addSession(OpenCodeDeletionFixture.selectedSessionID, directory: project, title: "Delete me")
        try host.addSession(
            OpenCodeDeletionFixture.subagentSessionID, directory: project, parentID: OpenCodeDeletionFixture.selectedSessionID)
        try host.addSession(OpenCodeDeletionFixture.retainedSessionID, directory: project, title: "Keep me")
        try host.addUserPrompt("msg_selected", session: OpenCodeDeletionFixture.selectedSessionID, seq: 1, text: "Delete me")
        let adapter = try fixture.adapter(running: OpenCodeDeletionFixture.deletingScriptForOpenCode2)

        try adapter.delete(try fixture.selectedConversation())

        #expect(Array(try fixture.report().prefix(4)) == ["session", "delete", OpenCodeDeletionFixture.selectedSessionID, host.file.path])
        #expect(try adapter.discover().map(\.sessionID) == [OpenCodeDeletionFixture.retainedSessionID])
        #expect(try fixture.database.count("SELECT count(*) FROM session") == 3)
        #expect(try fixture.database.count("SELECT count(*) FROM session_message") == 0)
    }

    @Test func aDeletionOpenCode2DidNotMakeKeepsTheSession() throws {
        let fixture = try OpenCodeDeletionFixture()
        defer { fixture.remove() }
        let host = try OpenCodeSessionV2DatabaseFixture(upgrading: fixture.database)
        try host.addSession(OpenCodeDeletionFixture.selectedSessionID, directory: fixture.projectDirectory.path, title: "Delete me")
        let adapter = try fixture.adapter(running: "#!/bin/sh\nexit 0\n")

        #expect(throws: OpenCodeConversationDeletionError.sessionStillPresent) { try adapter.delete(try fixture.selectedConversation()) }

        #expect(try adapter.discover().map(\.sessionID) == [OpenCodeDeletionFixture.selectedSessionID])
    }
}
