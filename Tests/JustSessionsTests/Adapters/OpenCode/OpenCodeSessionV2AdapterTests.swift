import Foundation
import Testing

@testable import JustSessions

struct OpenCodeSessionV2AdapterTests {
    @Test func listsOpenCode2SessionsAndIgnoresTheTablesAnUpgradeLeftBehind() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let database = try OpenCodeSessionV2DatabaseFixture(file: root.appendingPathComponent("opencode.db"), keepsLegacyTables: true)
        try database.rows.addSession("ses_deletedin2x01", title: "Deleted in OpenCode 2")
        try database.rows.addSession("ses_migrated00001", title: "Title before the upgrade")
        try database.addSession("ses_migrated00001", title: "Renamed in OpenCode 2", updatedAt: 1_796_000_000_500)
        try database.addSession("ses_new2x0000001", title: nil)
        try database.addSession("ses_subagent00001", title: "Subtask", parentID: "ses_migrated00001")
        try database.addSession("ses_archived00001", archivedAt: 1_796_000_000_000)

        let found = try OpenCodeAdapter(databaseFile: database.file).discover()

        #expect(Set(found.map(\.sessionID)) == ["ses_migrated00001", "ses_new2x0000001", "ses_subagent00001"])
        let migrated = try #require(found.first { $0.sessionID == "ses_migrated00001" })
        #expect(migrated.suggestedTitle == "Renamed in OpenCode 2")
        #expect(migrated.updatedAt == Date(timeIntervalSince1970: 1_796_000_000.5))
        #expect(found.first { $0.sessionID == "ses_new2x0000001" }?.suggestedTitle == ConversationMetadata.untitledConversationTitle)
        #expect(found.first { $0.sessionID == "ses_subagent00001" }?.parentSessionID == "ses_migrated00001")
    }

    @Test func sessionLookupsReadOnlyTheOpenCode2Table() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let database = try OpenCodeSessionV2DatabaseFixture(file: root.appendingPathComponent("opencode.db"), keepsLegacyTables: true)
        try database.rows.addSession("ses_deletedin2x01", directory: "/Users/me/app")
        try database.addSession("ses_toplevel00001", directory: "/Users/me/app")
        try database.addSession("ses_subagent00001", directory: "/Users/me/app", parentID: "ses_toplevel00001")

        #expect(try OpenCodeDatabase.containsSession("ses_toplevel00001", in: database.file))
        #expect(try OpenCodeDatabase.containsSession("ses_subagent00001", in: database.file))
        #expect(try !OpenCodeDatabase.containsSession("ses_deletedin2x01", in: database.file))
        #expect(try OpenCodeDatabase.containsTopLevelSession("ses_toplevel00001", in: database.file))
        #expect(try !OpenCodeDatabase.containsTopLevelSession("ses_subagent00001", in: database.file))
        #expect(try OpenCodeDatabase.containsTopLevelSession("ses_toplevel00001", projectPath: "/Users/me/app", in: database.file))
        #expect(try !OpenCodeDatabase.containsTopLevelSession("ses_toplevel00001", projectPath: "/Users/me/other", in: database.file))
        #expect(try !OpenCodeDatabase.containsTopLevelSession("ses_deletedin2x01", projectPath: "/Users/me/app", in: database.file))
    }

    /// OpenCode 2's TUI has no `--fork`, and an unknown option makes it print its help and quit.
    @Test func anOpenCode2SessionBranchesThroughTheAppsPluginAndA1xSessionWithFork() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let openCode2 = try OpenCodeSessionV2DatabaseFixture(file: root.appendingPathComponent("opencode-2.db"))
        let openCode1 = try OpenCodeDatabaseFixture(file: root.appendingPathComponent("opencode-1.db"))
        let adapter = OpenCodeAdapter()
        let openCode2Session = Conversation.fixture(provider: .opencode, sessionID: "ses_toplevel00001", sourceFile: openCode2.file)
        let openCode1Session = Conversation.fixture(provider: .opencode, sessionID: "ses_toplevel00002", sourceFile: openCode1.file)

        #expect(adapter.arguments(for: openCode2Session, action: .branch).isEmpty)
        #expect(
            adapter.environment(for: openCode2Session, action: .branch)
                == [OpenCode2LiveSessionPlugin.branchFromSessionVariable: "ses_toplevel00001"])
        #expect(adapter.arguments(for: openCode2Session, action: .resume) == ["--session", "ses_toplevel00001"])
        #expect(adapter.environment(for: openCode2Session, action: .resume).isEmpty)
        #expect(adapter.arguments(for: openCode1Session, action: .branch) == ["--session", "ses_toplevel00002", "--fork"])
        #expect(adapter.environment(for: openCode1Session, action: .branch).isEmpty)
    }
}
