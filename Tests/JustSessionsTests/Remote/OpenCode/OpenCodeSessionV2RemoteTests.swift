import Foundation
import Testing

@testable import JustSessions

struct OpenCodeSessionV2RemoteTests {
    typealias Rows = OpenCodeSessionV2DatabaseFixture
    static let startedIn2xSessionID = "ses_started2x0001"
    static let selectedSessionID = OpenCodeDeletionFixture.selectedSessionID
    static let subagentSessionID = OpenCodeDeletionFixture.subagentSessionID

    @Test func mirrorOfAnUpgradedHostListsItsOpenCode2SessionsWithTheirPreviewsButNoSecrets() throws {
        let fixture = try RemoteOpenCodeFixture()
        defer { fixture.remove() }
        let host = try Rows(upgrading: fixture.hostDatabase)
        let project = RemoteOpenCodeFixture.projectPath
        try host.addSession(Self.selectedSessionID, directory: project, title: "Delete me")
        try host.addSession(Self.subagentSessionID, directory: project, title: "secret-subtask-title", parentID: Self.selectedSessionID)
        try host.addSession(Self.startedIn2xSessionID, directory: project, title: "Started in OpenCode 2", revertMessageID: "msg_undone")
        try host.addSession("ses_archived00001", directory: project, archivedAt: 1)
        try host.addUserPrompt("msg_selected", session: Self.selectedSessionID, seq: 1, text: "Delete me")
        try host.addUserPrompt("msg_subagent", session: Self.subagentSessionID, seq: 1, text: "secret-subtask-prompt")
        try Self.addConversationWithEverythingAPreviewLeavesOut(to: host, session: Self.startedIn2xSessionID)

        let conversations = try fixture.discovery.discover(host: "devbox")

        #expect(Set(conversations.map(\.sessionID)) == [Self.selectedSessionID, Self.startedIn2xSessionID])
        #expect(conversations.allSatisfy { $0.host == .ssh("devbox") && $0.sourceFile == fixture.mirrorDatabase })
        let started = try #require(conversations.first { $0.sessionID == Self.startedIn2xSessionID })
        #expect(started.projectPath == project)
        #expect(started.suggestedTitle == "Started in OpenCode 2")
        let preview = try OpenCodeTranscriptReader().read(started.sourceFile, sessionID: started.sessionID).entries.map(\.content)
        #expect(preview == (try OpenCodeTranscriptReader().read(host.file, sessionID: started.sessionID)).entries.map(\.content))
        #expect(
            preview == [
                .userMessage("Compare @notes.txt\n\n[Image]"), .toolCalls(["bash · cat .env"]), .assistantMessage("Compared."),
                .toolCalls(["read · /srv/a.swift"]), .assistantMessage("Read it."), .note(TranscriptBuilder.compactionNoteText),
                .toolCalls(["shell · git status"]), .note(OpenCodeTranscriptReader.undoneMessagesNoteText),
            ])
        let mirrored = String(decoding: try Data(contentsOf: fixture.mirrorDatabase), as: UTF8.self)
        for secret in [
            "secret-access-token", "secret-credential", "secret-mentioned-bytes", "secret-image-bytes", "secret-reasoning",
            "secret-tool-output", "secret-inline-output", "secret-inline-reasoning", "secret-compaction-summary",
            "secret-shell-output", "secret-system-prompt", "secret-revert-patch", "secret-snapshot-file", "secret-subtask", "Keep me",
        ] {
            #expect(!mirrored.contains(secret), "The mirror holds \(secret)")
        }
        #expect(mirrored.contains("cat .env"))
    }

    @Test func aHostFromBeforeSessionPartMirrorsTheRepliesItKeptInline() throws {
        let fixture = try RemoteOpenCodeFixture()
        defer { fixture.remove() }
        let source = try Rows(file: fixture.root.appendingPathComponent("opencode-2.1.db"), hasSessionPartTable: false)
        try source.addSession("ses_beforeparts01", directory: "/srv/app", title: "Before parts")
        try source.addUserPrompt("msg_a", session: "ses_beforeparts01", seq: 1, text: "Hello")
        try source.addMessage(
            "msg_b", session: "ses_beforeparts01", type: "assistant", seq: 2,
            data: Rows.assistantData(content: [Rows.tool("bash", input: ["command": "ls"]), Rows.text("Hi there")]))

        let result = try #require(
            fixture.runner(environment: ["OPENCODE_DB": source.file.path]).run(
                "devbox", OpenCodeRemoteSnapshotCommand.create(on: "devbox"), 30))

        #expect(result.exitStatus == 0, "\(result.output)")
        let path = try #require(OpenCodeRemoteSnapshotCommand.snapshotPath(in: result.output))
        defer { try? FileManager.default.removeItem(atPath: path) }
        let snapshot = URL(fileURLWithPath: path).appendingPathComponent("opencode.db")
        #expect(try OpenCodeAdapter(databaseFile: snapshot).discover().map(\.sessionID) == ["ses_beforeparts01"])
        #expect(
            try OpenCodeTranscriptReader().read(snapshot, sessionID: "ses_beforeparts01").entries.map(\.content) == [
                .userMessage("Hello"), .toolCalls(["bash · ls"]), .assistantMessage("Hi there"),
            ])
        let mirrored = String(decoding: try Data(contentsOf: snapshot), as: UTF8.self)
        #expect(!mirrored.contains("secret-tool-output") && !mirrored.contains("secret-access-token"))
    }

    @Test func deletingOnAnOpenCode2HostDropsOnlyThatSessionFromTheMirror() throws {
        let fixture = try RemoteOpenCodeFixture()
        defer { fixture.remove() }
        let host = try Rows(upgrading: fixture.hostDatabase)
        let project = RemoteOpenCodeFixture.projectPath
        try host.addSession(Self.selectedSessionID, directory: project, title: "Delete me")
        try host.addSession(Self.subagentSessionID, directory: project, parentID: Self.selectedSessionID)
        try host.addSession(Self.startedIn2xSessionID, directory: project, title: "Keep me")
        try host.addUserPrompt("msg_selected", session: Self.selectedSessionID, seq: 1, text: "Delete me")
        try host.addAssistantReply("msg_selected_reply", session: Self.selectedSessionID, seq: 2, content: [Rows.text("Deleted reply")])
        try host.addUserPrompt("msg_kept", session: Self.startedIn2xSessionID, seq: 1, text: "Keep me")
        let selected = try fixture.mirroredConversation()

        try fixture.deletion(running: OpenCodeDeletionFixture.deletingScriptForOpenCode2).delete(selected)

        #expect(try host.rows.count("SELECT count(*) FROM session_v2") == 1)
        #expect(try OpenCodeAdapter(databaseFile: fixture.mirrorDatabase).discover().map(\.sessionID) == [Self.startedIn2xSessionID])
        let mirror = try OpenCodeDatabaseFixture(file: fixture.mirrorDatabase, createsTables: false)
        #expect(try mirror.count("SELECT count(*) FROM session_message") == 1)
        #expect(try mirror.count("SELECT count(*) FROM session_part") == 0)
        #expect(try fixture.discovery.readMirror(host: "devbox").map(\.sessionID) == [Self.startedIn2xSessionID])
    }

    @Test func aSessionOpenCode2NoLongerHasCountsAsDeleted() throws {
        let fixture = try RemoteOpenCodeFixture()
        defer { fixture.remove() }
        let host = try Rows(upgrading: fixture.hostDatabase)
        try host.addSession(Self.selectedSessionID, directory: RemoteOpenCodeFixture.projectPath, title: "Delete me")
        try host.addSession(Self.startedIn2xSessionID, directory: RemoteOpenCodeFixture.projectPath, title: "Keep me")
        let selected = try fixture.mirroredConversation()
        try host.rows.execute("DELETE FROM session_v2 WHERE id = ?", [Self.selectedSessionID])

        try fixture.deletion(running: OpenCodeDeletionFixture.deletingScriptForOpenCode2).delete(selected)

        #expect(try OpenCodeAdapter(databaseFile: fixture.mirrorDatabase).discover().map(\.sessionID) == [Self.startedIn2xSessionID])
    }

    private static func addConversationWithEverythingAPreviewLeavesOut(to host: Rows, session: String) throws {
        try host.addUserPrompt(
            "msg_prompt", session: session, seq: 1, text: "Compare @notes.txt",
            files: [
                [
                    "data": "secret-mentioned-bytes", "mime": "text/plain", "name": "notes.txt", "source": ["type": "inline"],
                    "mention": ["start": 8],
                ],
                ["data": "secret-image-bytes", "mime": "image/png", "source": ["type": "inline"]],
            ])
        try host.addAssistantReply(
            "msg_reply", session: session, seq: 2,
            content: [
                ["type": "reasoning", "text": "secret-reasoning"], Rows.tool("bash", input: ["command": "cat .env"]),
                Rows.text("Compared."),
            ])
        try host.addMessage(
            "msg_migrated", session: session, type: "assistant", seq: 3,
            data: Rows.assistantData(content: [
                Rows.tool("read", input: ["filePath": "/srv/a.swift"], output: "secret-inline-output"),
                ["type": "reasoning", "text": "secret-inline-reasoning"], Rows.text("Read it."),
            ]))
        try host.addMessage(
            "msg_compaction", session: session, type: "compaction", seq: 4,
            data: ["status": "completed", "reason": "auto", "summary": "secret-compaction-summary"])
        try host.addMessage(
            "msg_shell", session: session, type: "shell", seq: 5,
            data: ["shellID": "sh_1", "command": "git status", "status": "exited", "output": "secret-shell-output"])
        try host.addMessage("msg_system", session: session, type: "system", seq: 6, data: ["text": "secret-system-prompt"])
        try host.addUserPrompt("msg_undone", session: session, seq: 7, text: "Undone prompt")
    }
}
