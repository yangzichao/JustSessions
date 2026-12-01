import Foundation
import Testing

@testable import JustSessions

@MainActor
struct ProjectFileBrowserTests {
    private let project = ProjectLocation(host: .thisMac, path: "/p")
    private let remoteProject = ProjectLocation(host: .ssh("devbox"), path: "/home/me/api")

    private func folder(_ path: String) -> ProjectFileEntry {
        ProjectFileEntry(name: (path as NSString).lastPathComponent, path: path, isFolder: true)
    }

    private func file(_ path: String) -> ProjectFileEntry {
        ProjectFileEntry(name: (path as NSString).lastPathComponent, path: path, isFolder: false)
    }

    private func waitForListings(_ browser: ProjectFileBrowser) async throws {
        try await ProjectFilesWaiting.until { browser.loadingFolders.isEmpty }
        #expect(browser.loadingFolders.isEmpty)
    }

    @Test func nothingIsListedUntilTheFilesViewShows() async throws {
        let folders = FakeProjectFolders(["/p": [file("/p/README.md"), folder("/p/src")]])
        let browser = ProjectFileBrowser(lister: folders.lister, folderWatching: .off)

        browser.show(project, hostIsDisconnected: false)

        #expect(folders.requests.isEmpty)
        #expect(browser.loadingFolders.isEmpty)

        browser.setShown(true)
        try await waitForListings(browser)

        #expect(folders.requests == ["/p"])
        #expect(browser.tree?.rows.map(\.entry.name) == ["src", "README.md"])
    }

    @Test func aDisconnectedHostIsNotContactedUntilItConnects() async throws {
        let folders = FakeProjectFolders(["/home/me/api": [file("/home/me/api/main.go")]])
        let browser = ProjectFileBrowser(lister: folders.lister, folderWatching: .off)
        browser.setShown(true)

        browser.show(remoteProject, hostIsDisconnected: true)
        browser.refresh()
        browser.toggleFolder("/home/me/api/cmd")

        #expect(folders.requests.isEmpty)
        #expect(browser.isHostDisconnected)

        browser.setHostDisconnected(false)
        try await waitForListings(browser)

        #expect(folders.requests == ["/home/me/api"])
        #expect(browser.tree?.rows.map(\.entry.name) == ["main.go"])
    }

    @Test func expandingAFolderListsItAndRefreshListsEveryFolderThatShows() async throws {
        let folders = FakeProjectFolders([
            "/p": [folder("/p/src"), folder("/p/docs")],
            "/p/src": [file("/p/src/main.swift")],
        ])
        let browser = ProjectFileBrowser(lister: folders.lister, folderWatching: .off)
        browser.setShown(true)
        browser.show(project, hostIsDisconnected: false)
        try await waitForListings(browser)

        browser.toggleFolder("/p/src")
        try await waitForListings(browser)

        #expect(browser.tree?.rows.map(\.entry.name) == ["docs", "src", "main.swift"])

        browser.refresh()
        try await waitForListings(browser)

        #expect(folders.requests.sorted() == ["/p", "/p", "/p/src", "/p/src"])
    }

    @Test func aFolderThatCannotBeListedSaysWhyOnItsRow() async throws {
        let folders = FakeProjectFolders(["/p": [folder("/p/secret")]])
        folders.makeUnreadable("/p/secret")
        let browser = ProjectFileBrowser(lister: folders.lister, folderWatching: .off)
        browser.setShown(true)
        browser.show(project, hostIsDisconnected: false)
        try await waitForListings(browser)

        browser.toggleFolder("/p/secret")
        try await waitForListings(browser)

        #expect(browser.failures["/p/secret"] == ProjectFolderListingError.noPermission("/p/secret").localizedDescription)
        #expect(browser.rootFailure == nil)
        #expect(browser.tree?.hasListing(of: "/p/secret") == false)
    }

    @Test func aListingThatFinishesAfterAnotherProjectIsChosenIsDropped() async throws {
        let folders = FakeProjectFolders([
            "/p": [file("/p/old.txt")],
            "/home/me/api": [file("/home/me/api/new.txt")],
        ])
        folders.hold("/p")
        let browser = ProjectFileBrowser(lister: folders.lister, folderWatching: .off)
        browser.setShown(true)
        browser.show(project, hostIsDisconnected: false)
        try await ProjectFilesWaiting.until { folders.requests == ["/p"] }

        browser.show(remoteProject, hostIsDisconnected: false)
        try await waitForListings(browser)
        folders.release("/p")
        try await ProjectFilesWaiting.until { folders.answeredRequestCount == 2 }
        try await Task.sleep(for: .milliseconds(200))

        #expect(browser.project == remoteProject)
        #expect(browser.tree?.rows.map(\.entry.name) == ["new.txt"])
        #expect(browser.loadingFolders.isEmpty)
    }

    @Test func aChangeOnThisMacListsTheChangedFolderAgainWhileShown() async throws {
        let projectFolder = try ProjectFilesFixture()
        defer { projectFolder.remove() }
        try projectFolder.write("", to: "a.txt")
        let folderWatching = FakeFolderWatching()
        let browser = ProjectFileBrowser(folderWatching: folderWatching.folderWatching)
        browser.show(ProjectLocation(host: .thisMac, path: projectFolder.path), hostIsDisconnected: false)
        #expect(folderWatching.watchedRootPaths.isEmpty)

        browser.setShown(true)
        try await ProjectFilesWaiting.until { browser.tree?.rows.map(\.entry.name) == ["a.txt"] }
        #expect(folderWatching.watchedRootPaths == [projectFolder.path])
        try projectFolder.write("", to: "b.txt")
        folderWatching.reportChange(in: projectFolder.path)
        try await ProjectFilesWaiting.until { browser.tree?.rows.count == 2 }

        #expect(browser.tree?.rows.map(\.entry.name) == ["a.txt", "b.txt"])
        browser.setShown(false)
        #expect(folderWatching.watchedRootPaths.isEmpty)
    }

    @Test func revealingAFileListsTheFoldersLeadingToIt() async throws {
        let folders = FakeProjectFolders([
            "/p": [folder("/p/src")], "/p/src": [folder("/p/src/lib")], "/p/src/lib": [file("/p/src/lib/main.swift")],
        ])
        let browser = ProjectFileBrowser(lister: folders.lister, folderWatching: .off)
        browser.setShown(true)
        browser.show(project, hostIsDisconnected: false)
        try await waitForListings(browser)

        browser.reveal("/p/src/lib/main.swift")
        try await waitForListings(browser)

        #expect(browser.tree?.rows.map(\.entry.path) == ["/p/src", "/p/src/lib", "/p/src/lib/main.swift"])
    }
}
