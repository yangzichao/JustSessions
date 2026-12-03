import Foundation
import Testing

@testable import JustSessions

struct UsedProjectsTests {
    @Test func theFirstLoadCountsTheProjectsOfTabsOpenAtTheLastQuit() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        TerminalTabsToReopen(tabs: [
            ReopenableTerminalTab(conversationID: "session", projectDirectoryKey: "/work/app", wasSelected: true),
            ReopenableTerminalTab(conversationID: nil, projectDirectoryKey: "ssh://devbox/home/me/api", wasSelected: false),
        ]).save(to: settings.userDefaults)

        let firstLoad = UsedProjects.load(from: settings.userDefaults)
        TerminalTabsToReopen(tabs: [
            ReopenableTerminalTab(conversationID: nil, projectDirectoryKey: "/work/later", wasSelected: true)
        ]).save(to: settings.userDefaults)
        let laterLoad = UsedProjects.load(from: settings.userDefaults)

        #expect(firstLoad.projectPaths == ["/work/app", "ssh://devbox/home/me/api"])
        #expect(laterLoad == firstLoad)
    }

    @Test func usedProjectsAreSavedAndForgotten() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        var used = UsedProjects.load(from: settings.userDefaults)
        #expect(used.projectPaths.isEmpty)

        used.markUsed(["/work/app"])
        used.markUsed(["/work/site"])
        used.save(to: settings.userDefaults)
        #expect(UsedProjects.load(from: settings.userDefaults).projectPaths == ["/work/app", "/work/site"])

        used.forget(["/work/app", "/work/unknown"])
        used.save(to: settings.userDefaults)
        #expect(UsedProjects.load(from: settings.userDefaults).projectPaths == ["/work/site"])
    }
}
