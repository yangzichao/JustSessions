import Foundation
import Testing

@testable import JustSessions

@MainActor
struct ProjectUseTests {
    @Test func onlyProjectsUsedInTheAppStayAboveOtherProjects() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let conversations = generatedConversations(count: 40, on: .thisMac)
        store.replaceConversations(on: .thisMac, with: conversations)
        let pinned = conversations[1].projectDirectoryKey
        let renamed = conversations[2].projectDirectoryKey
        let withPinnedSession = conversations[3]
        let withBookmarkedSession = conversations[4]
        let added = conversations[5].projectDirectoryKey
        let withTab = conversations[6]
        #expect(listedProjectIDs(in: store, on: .thisMac).isEmpty)

        store.setPinned(true, projectPath: pinned)
        store.renameProject(renamed, to: "Renamed")
        store.setPinned(true, conversation: withPinnedSession)
        store.toggleMessageBookmark(on: bookmarkableMessage, in: withBookmarkedSession)
        store.showProjectInSidebar(added)
        store.openTerminal(terminal(resuming: withTab))
        defer { store.closeAllTerminals() }

        let used: Set = [
            pinned, renamed, withPinnedSession.projectDirectoryKey, withBookmarkedSession.projectDirectoryKey, added,
            withTab.projectDirectoryKey,
        ]
        #expect(Set(listedProjectIDs(in: store, on: .thisMac)) == used)
        #expect(Set(otherProjectIDs(in: store, on: .thisMac)) == Set(conversations.map(\.projectDirectoryKey)).subtracting(used))
        #expect(store.usedProjects.projectPaths == [added, withTab.projectDirectoryKey])
    }

    @Test func aTabOpenedInOneWindowLiftsItsProjectInEveryWindowAndAfterRelaunch() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        RemoteHostList(hosts: ["devbox"]).save(to: settings.userDefaults)
        let registry = WorkspaceWindowRegistry()
        let firstWindow = ConversationStore(
            adapters: [], userDefaults: settings.userDefaults, windowRegistry: registry, startsBackgroundPolling: false
        )
        let secondWindow = ConversationStore(
            adapters: [], userDefaults: settings.userDefaults, windowRegistry: registry, startsBackgroundPolling: false
        )
        let host = SessionHost.ssh("devbox")
        let conversations = generatedConversations(count: 35, on: host)
        firstWindow.replaceConversations(on: host, with: conversations)
        secondWindow.replaceConversations(on: host, with: conversations)

        firstWindow.openTerminal(terminal(resuming: conversations[7]))
        defer { firstWindow.closeAllTerminals() }

        #expect(listedProjectIDs(in: secondWindow, on: host) == [conversations[7].projectDirectoryKey])
        let relaunched = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        relaunched.replaceConversations(on: host, with: conversations)
        #expect(listedProjectIDs(in: relaunched, on: host) == [conversations[7].projectDirectoryKey])
    }

    @Test func archivingAProjectForgetsItsUseAndRestoringItCountsAgain() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let project = "/work/app"
        store.showProjectInSidebar(project)

        store.removeProjectsFromSidebar([project])
        #expect(!store.usedProjects.contains(project))
        #expect(!UsedProjects.load(from: settings.userDefaults).contains(project))

        store.showProjectInSidebar(project)
        #expect(store.usedProjects.contains(project))
    }

    private func listedProjectIDs(in store: ConversationStore, on host: SessionHost) -> [String] {
        section(in: store, on: host).listedProjects.map(\.id)
    }

    private func otherProjectIDs(in store: ConversationStore, on host: SessionHost) -> [String] {
        section(in: store, on: host).otherProjects.map(\.id)
    }

    private func section(in store: ConversationStore, on host: SessionHost) -> HostProjectSection {
        HostProjectSection(
            host: host,
            projects: store.sidebarProjectGroups.filter { $0.host == host },
            projectUse: store.projectUse
        )
    }

    private func generatedConversations(count: Int, on host: SessionHost) -> [Conversation] {
        (0..<count).map { index in
            Conversation.fixture(
                projectPath: "/work/generated/run-\(index)",
                updatedAt: Date(timeIntervalSince1970: 1_790_000_000 - Double(index) * 60),
                host: host
            )
        }
    }

    private func terminal(resuming conversation: Conversation) -> TerminalSession {
        TerminalSession(
            engine: .swiftTerm,
            conversation: conversation,
            provider: conversation.provider,
            projectPath: conversation.projectPath,
            action: .resume,
            displayTitle: "Open session",
            command: NativeCLICommand(
                executablePath: "/usr/bin/true", arguments: [], workingDirectory: "/tmp", environment: []),
            host: conversation.host
        )
    }

    private var bookmarkableMessage: TranscriptEntry {
        TranscriptEntry(
            id: TranscriptPageIdentity.entryID(record: 2, part: 0), content: .userMessage("Keep this"),
            timestamp: nil, startsTurn: true)
    }
}
