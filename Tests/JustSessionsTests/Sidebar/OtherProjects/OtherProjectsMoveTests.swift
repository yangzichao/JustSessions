import Foundation
import Testing

@testable import JustSessions

@MainActor
struct OtherProjectsMoveTests {
    @Test func projectsUnderOtherProjectsMoveOutAndProjectsListedOnlyByUseMoveIn() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let conversations = generatedConversations(count: 35)
        store.replaceConversations(on: .thisMac, with: conversations)
        let usedOnly = conversations[0].projectDirectoryKey
        let pinned = conversations[1].projectDirectoryKey
        let renamed = conversations[2].projectDirectoryKey
        let unused = conversations[3].projectDirectoryKey
        store.markProjectsUsed([usedOnly, pinned, renamed])
        store.setPinned(true, projectPath: pinned)
        store.renameProject(renamed, to: "Renamed")

        let section = section(in: store)
        #expect(section.otherProjectsMove(forProject: usedOnly) == .intoOtherProjects)
        #expect(section.otherProjectsMove(forProject: pinned) == nil)
        #expect(section.otherProjectsMove(forProject: renamed) == nil)
        #expect(section.otherProjectsMove(forProject: unused) == .outOfOtherProjects)
    }

    @Test func movingOutListsTheProjectsAndMovingInPutsThemBack() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let conversations = generatedConversations(count: 35)
        store.replaceConversations(on: .thisMac, with: conversations)
        let moved: Set = [conversations[4].projectDirectoryKey, conversations[9].projectDirectoryKey]

        store.markProjectsUsed(moved)
        #expect(Set(section(in: store).listedProjects.map(\.id)) == moved)

        store.forgetUsedProjects(moved)
        #expect(section(in: store).listedProjects.isEmpty)
        #expect(!UsedProjects.load(from: settings.userDefaults).projectPaths.contains { moved.contains($0) })
    }

    @Test func nothingMovesInWhileTheHostShowsNoOtherProjectsRow() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let conversations = generatedConversations(count: 31)
        store.replaceConversations(on: .thisMac, with: conversations)
        store.markProjectsUsed(Set(conversations.dropFirst().map(\.projectDirectoryKey)))

        let section = section(in: store)
        #expect(section.otherProjects.isEmpty)
        #expect(section.listedProjects.allSatisfy { section.otherProjectsMove(forProject: $0.id) == nil })
    }

    @Test func aProjectMovedOutIsTheOneToReveal() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let conversations = generatedConversations(count: 35)
        store.replaceConversations(on: .thisMac, with: conversations)
        store.markProjectsUsed([conversations[0].projectDirectoryKey])
        let before = OtherProjectsMembership(sections: [section(in: store)])

        store.markProjectsUsed([conversations[20].projectDirectoryKey])
        let after = OtherProjectsMembership(sections: [section(in: store)])

        #expect(after.firstProjectMovedOut(since: before) == conversations[20].projectDirectoryKey)
        #expect(after.firstProjectMovedOut(since: after) == nil)
    }

    @Test func nothingIsRevealedWhenTheOtherProjectsRowGoesAway() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let conversations = generatedConversations(count: 35)
        store.replaceConversations(on: .thisMac, with: conversations)
        let before = OtherProjectsMembership(sections: [section(in: store)])

        let searching = OtherProjectsMembership(sections: [HostProjectSection(host: .thisMac, projects: store.sidebarProjectGroups)])

        #expect(searching.firstProjectMovedOut(since: before) == nil)
    }

    private func section(in store: ConversationStore) -> HostProjectSection {
        HostProjectSection(host: .thisMac, projects: store.sidebarProjectGroups, projectUse: store.projectUse)
    }

    private func generatedConversations(count: Int) -> [Conversation] {
        (0..<count).map { index in
            Conversation.fixture(
                projectPath: "/work/generated/run-\(index)",
                updatedAt: Date(timeIntervalSince1970: 1_790_000_000 - Double(index) * 60)
            )
        }
    }
}
