import Foundation
import Testing

@testable import JustSessions

@MainActor
struct HostProjectListRowsTests {
    @Test func aCollapsedRowFollowsTheListedProjectsWithNothingUnderIt() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = storeWithGeneratedProjects(count: 35, settings: settings)
        let used = store.sidebarProjectGroups[3].id
        store.markProjectsUsed([used])

        let rows = section(in: store).listRows(showingOtherProjects: false)

        #expect(rows.map(\.id) == [.project(path: used), .otherProjects(host: .thisMac)])
    }

    @Test func anExpandedRowListsItsProjectsUnderItInTheSameList() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = storeWithGeneratedProjects(count: 35, settings: settings)
        let used = store.sidebarProjectGroups[3].id
        store.markProjectsUsed([used])
        let section = section(in: store)

        let rows = section.listRows(showingOtherProjects: true)

        #expect(
            rows.map(\.id)
                == [.project(path: used), .otherProjects(host: .thisMac)] + section.otherProjects.map { .project(path: $0.id) })
        #expect(section.otherProjects.count == 34)
    }

    @Test func aHostWithoutOtherProjectsListsOnlyItsProjects() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = storeWithGeneratedProjects(count: 30, settings: settings)

        let rows = section(in: store).listRows(showingOtherProjects: true)

        #expect(rows.map(\.id) == store.sidebarProjectGroups.map { .project(path: $0.id) })
    }

    private func storeWithGeneratedProjects(count: Int, settings: IsolatedUserDefaults) -> ConversationStore {
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let conversations = (0..<count).map { index in
            Conversation.fixture(
                projectPath: "/work/generated/run-\(index)",
                updatedAt: Date(timeIntervalSince1970: 1_790_000_000 - Double(index) * 60)
            )
        }
        store.replaceConversations(on: .thisMac, with: conversations)
        return store
    }

    private func section(in store: ConversationStore) -> HostProjectSection {
        HostProjectSection(host: .thisMac, projects: store.sidebarProjectGroups, projectUse: store.projectUse)
    }
}
