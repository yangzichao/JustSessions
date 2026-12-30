import Foundation
import Testing

@testable import JustSessions

struct SessionCatalogTests {
    @Test func theCurrentProjectIsTheNearestFolderWithSessions() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let older = try fixture.addSession(in: fixture.appProject, prompts: ["Older"], at: "2026-12-01T10:00:00Z")
        let newer = try fixture.addSession(in: fixture.appProject, prompts: ["Newer"], at: "2026-12-02T10:00:00Z")
        try fixture.addSession(in: fixture.otherProject, prompts: ["Elsewhere"])

        for folder in [fixture.appProject, fixture.appProject.appendingPathComponent("Sources/Deep")] {
            let listing = try await fixture.catalog(workingDirectory: folder).listing(in: SessionCatalogScope())
            #expect(listing.sessions.sessionIDs == [newer, older])
            #expect(listing.project?.path == fixture.appProject.path)
        }
    }

    @Test func theHomeFolderIsTheCurrentProjectOnlyInItself() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let homeSession = try fixture.addSession(in: fixture.root, prompts: ["At home"])

        let atHome = try await fixture.catalog(workingDirectory: fixture.root).listing(in: SessionCatalogScope())
        #expect(atHome.sessions.sessionIDs == [homeSession])
        let belowHome = try await fixture.catalog(workingDirectory: fixture.appProject).listing(in: SessionCatalogScope())
        #expect(belowHome.sessions.isEmpty)
        #expect(belowHome.project?.path == fixture.appProject.path)
    }

    @Test func inAFolderWithoutSessionsTheRunningSessionsProjectIsTheCurrentOne() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let current = try fixture.addSession(in: fixture.appProject, prompts: ["Asking agent"])
        let running = RunningAppSessions(
            paneProcessIDs: ["justsessions-claude-\(current)": 40, "justsessions-codex-new-1": 41], ancestorProcessIDs: [70, 40, 2])

        let listing = try await fixture.catalog(workingDirectory: URL(fileURLWithPath: "/usr/lib"), running: running)
            .listing(in: SessionCatalogScope())

        #expect(listing.sessions.sessionIDs == [current])
        #expect(listing.sessions.first?.isCurrent == true)
        #expect(listing.sessions.first?.isRunning == true)
    }

    @Test func anAgentsOwnVariableNamesTheSessionThatAsks() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let asking = try fixture.addSession(in: fixture.appProject, prompts: ["Asking agent"], at: "2026-12-02T10:00:00Z")
        try fixture.addSession(in: fixture.appProject, prompts: ["Another"], at: "2026-12-01T10:00:00Z")
        let sessionIDs = AskingAgentEnvironment.sessionIDs(in: ["CLAUDE_CODE_SESSION_ID": asking, "PATH": "/usr/bin"])
        let running = RunningAppSessions(tmuxSessionNames: nil, currentSessionIDs: sessionIDs)

        let sessions = try await fixture.catalog(running: running).listing(in: SessionCatalogScope()).sessions

        #expect(sessions.map(\.isCurrent) == [true, false])
        #expect(sessions.map(\.isRunning) == [nil, nil])
    }

    @Test func aSubagentThatAsksCountsAsTheSessionsThatStartedIt() async throws {
        let main = Self.openCodeSession("ses_main", parent: nil)
        let subagent = Self.openCodeSession("ses_child", parent: "ses_main")
        let itsOwnSubagent = Self.openCodeSession("ses_grandchild", parent: "ses_child")
        let another = Self.openCodeSession("ses_another", parent: nil)
        let running = RunningAppSessions(
            tmuxSessionNames: nil, currentSessionIDs: AskingAgentEnvironment.sessionIDs(in: ["OPENCODE_SESSION_ID": "ses_grandchild"]))
        let catalog = SessionCatalog(
            adapters: [StaticConversationAdapter(discoveredConversations: [main, subagent, itsOwnSubagent, another])],
            customizations: SessionCatalogCustomizations(), runningSessions: { running }, workingDirectory: "/usr/lib",
            homeDirectory: "/Users/someone")

        let listing = try await catalog.listing(in: SessionCatalogScope())

        #expect(listing.project?.path == main.projectPath)
        #expect(listing.sessions.filter(\.isCurrent).sessionIDs == ["ses_main"])
        #expect(Set(listing.sessions.sessionIDs) == ["ses_main", "ses_another"])
    }

    @Test func anotherProjectIsNamedByItsPathAlsoARelativeOne() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        try fixture.addSession(in: fixture.appProject, prompts: ["Here"])
        let other = try fixture.addSession(in: fixture.otherProject, prompts: ["There"])

        for name in [fixture.otherProject.path, "../other", "../other/"] {
            let listing = try await fixture.catalog().listing(in: SessionCatalogScope(projects: .named(name)))
            #expect(listing.sessions.sessionIDs == [other], "\(name)")
        }
        let everywhere = try await fixture.catalog().listing(in: SessionCatalogScope(projects: .all))
        #expect(everywhere.sessions.count == 2)
        #expect(everywhere.project == nil)
    }

    @Test func sshHostsAreReadFromTheirCopiesOnlyWhenAskedFor() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        try fixture.addSession(in: fixture.appProject, prompts: ["Here"])
        let remote = Conversation(
            provider: .codex, sessionID: UUID().uuidString, projectPath: "/srv/app", suggestedTitle: "On the host", updatedAt: .now,
            sourceFile: fixture.root, host: .ssh("build"))
        var catalog = fixture.catalog()
        catalog.customizations.remoteHosts = ["build"]
        catalog.readRemoteCopy = { host, provider in host == "build" && provider == .codex ? [remote] : [] }

        #expect(try await catalog.listing(in: SessionCatalogScope()).sessions.count == 1)
        #expect(try await catalog.listing(in: SessionCatalogScope(projects: .all)).sessions.count == 2)
        let onHost = try await catalog.listing(in: SessionCatalogScope(projects: .named("build:/srv/app")))
        #expect(onHost.sessions.sessionIDs == [remote.sessionID])
        #expect(onHost.sessions.first?.isRunning == nil)
        #expect(onHost.place == "in build:/srv/app")
        await #expect(throws: SessionCommandUsageError.self) {
            try await catalog.listing(in: SessionCatalogScope(projects: .named("unknown:/srv/app")))
        }
    }

    @Test func namesArchivesAndHiddenCLIsAreThoseOfTheApp() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let archived = try fixture.addSession(in: fixture.appProject, prompts: ["Archived"], at: "2026-12-01T10:00:00Z")
        let renamed = try fixture.addSession(in: fixture.appProject, prompts: ["First prompt"], at: "2026-12-02T10:00:00Z")
        var catalog = fixture.catalog()
        catalog.customizations.titles = ConversationTitleAliases(customTitlesByConversationID: ["Claude Code:\(renamed)": "My name"])
        catalog.customizations.archivedSessions = ArchivedSessions(archivedConversationIDs: ["Claude Code:\(archived)"])

        #expect(try await catalog.listing(in: SessionCatalogScope()).sessions.map(\.title) == ["My name"])
        let withArchived = try await catalog.listing(in: SessionCatalogScope(includesArchived: true)).sessions
        #expect(withArchived.map(\.isArchived) == [false, true])

        catalog.customizations.hiddenProviders = HiddenConversationProviders(providers: [.claude])
        #expect(try await catalog.listing(in: SessionCatalogScope()).sessions.isEmpty)
        #expect(try await catalog.listing(in: SessionCatalogScope(provider: .claude)).sessions.sessionIDs == [renamed])
    }

    @Test func aCLIWhoseSessionsCannotBeReadIsNamedAndTheOthersAreListed() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        try fixture.addSession(in: fixture.appProject, prompts: ["Here"])
        var catalog = fixture.catalog()
        catalog.customizations.remoteHosts = ["build"]
        catalog.readRemoteCopy = { _, provider in
            if provider == .opencode { throw OpenCodeDatabaseError.unreadable }
            return []
        }

        let listing = try await catalog.listing(in: SessionCatalogScope(projects: .all))

        #expect(listing.sessions.count == 1)
        #expect(listing.failures.count == 1)
        #expect(listing.failures.first?.contains("OpenCode’s sessions on build") == true)
    }

    @Test func aFolderTheCommandMayNotReadIsNamedInsteadOfLookingEmpty() async throws {
        let fixture = try SessionCommandFixture()
        let conversations = fixture.root.appendingPathComponent(".gemini/antigravity-cli/conversations")
        try FileManager.default.createDirectory(at: conversations, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: conversations.path)
            fixture.remove()
        }
        let here = try fixture.addSession(in: fixture.appProject, prompts: ["Here"])
        var catalog = fixture.catalog()
        catalog.adapters.append(AntigravityAdapter(configurationDirectory: conversations.deletingLastPathComponent()))
        catalog.adapters.append(PiAdapter(sessionsDirectory: fixture.root.appendingPathComponent("never-used")))

        #expect(try await catalog.listing(in: SessionCatalogScope()).failures.isEmpty)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: conversations.path)
        let listing = try await catalog.listing(in: SessionCatalogScope())

        #expect(listing.sessions.sessionIDs == [here])
        #expect(listing.failures.count == 1)
        #expect(listing.failures.first?.contains("Antigravity’s sessions on this Mac") == true)
        #expect(listing.failures.first?.contains(conversations.path) == true)
    }

    private static func openCodeSession(_ sessionID: String, parent: String?) -> Conversation {
        Conversation(
            provider: .opencode, sessionID: sessionID, projectPath: "/srv/shop", suggestedTitle: sessionID, updatedAt: .now,
            sourceFile: URL(fileURLWithPath: "/srv/opencode.db"), host: .thisMac, parentSessionID: parent)
    }
}
