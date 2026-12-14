import Foundation
import Testing

@testable import JustSessions

@MainActor
struct ProjectFilesFollowingTests {
    private let appPath = "/work/app"
    private let toolsPath = "/work/tools"
    private let remotePath = "/home/me/api"

    private func makeFolders() -> FakeProjectFolders {
        FakeProjectFolders([
            appPath: [ProjectFileEntry(name: "App.swift", path: appPath + "/App.swift", isFolder: false)],
            toolsPath: [ProjectFileEntry(name: "tool.sh", path: toolsPath + "/tool.sh", isFolder: false)],
            remotePath: [ProjectFileEntry(name: "main.go", path: remotePath + "/main.go", isFolder: false)],
        ])
    }

    @Test func thePanelFollowsTheSelectedTabsProject() async throws {
        let fixture = try ProjectFilesFollowingFixture(folders: makeFolders())
        defer { fixture.close() }
        let appTab = fixture.openTab(in: appPath)
        try await fixture.showPanelFollowing()
        try await fixture.waitUntil { fixture.panel.browser.tree?.rows.map(\.entry.name) == ["App.swift"] }

        fixture.openTab(in: toolsPath)
        try await fixture.waitUntil { fixture.panel.browser.tree?.rows.map(\.entry.name) == ["tool.sh"] }

        fixture.store.selectTerminal(appTab.id)
        try await fixture.waitUntil { fixture.panel.browser.project == ProjectLocation(host: .thisMac, path: appPath) }
    }

    @Test func aHiddenPanelListsNothingUntilItShows() async throws {
        let fixture = try ProjectFilesFollowingFixture(folders: makeFolders())
        defer { fixture.close() }
        fixture.inputs.isPanelShown = false
        fixture.openTab(in: appPath)
        try await fixture.showPanelFollowing()

        #expect(fixture.panel.browser.project == ProjectLocation(host: .thisMac, path: appPath))
        #expect(fixture.folders.requests.isEmpty)

        fixture.inputs.isPanelShown = true
        try await fixture.waitUntil { fixture.folders.requests == [appPath] }
    }

    @Test func withNoTabSelectedThePanelFollowsThePreviewedSession() async throws {
        let fixture = try ProjectFilesFollowingFixture(folders: makeFolders())
        defer { fixture.close() }
        try await fixture.showPanelFollowing()
        #expect(fixture.panel.browser.project == nil)

        fixture.inputs.previewedConversation = Conversation.fixture(projectPath: appPath)
        try await fixture.waitUntil { fixture.panel.browser.project == ProjectLocation(host: .thisMac, path: appPath) }

        fixture.inputs.previewedConversation = Conversation.fixture(projectPath: toolsPath)
        try await fixture.waitUntil { fixture.panel.browser.project == ProjectLocation(host: .thisMac, path: toolsPath) }
    }

    @Test func aPreviewedSessionDoesNotMoveThePanelOffTheSelectedTab() async throws {
        let fixture = try ProjectFilesFollowingFixture(folders: makeFolders())
        defer { fixture.close() }
        fixture.openTab(in: appPath)
        try await fixture.showPanelFollowing()

        fixture.inputs.previewedConversation = Conversation.fixture(projectPath: toolsPath)
        try await fixture.settle()

        #expect(fixture.panel.browser.project == ProjectLocation(host: .thisMac, path: appPath))
    }

    @Test func aFileAskedForFromATabShowsThePanelAndOpensTheFileInItsOwnTab() async throws {
        let fixture = try ProjectFilesFollowingFixture(folders: makeFolders())
        defer { fixture.close() }
        fixture.inputs.isPanelShown = false
        fixture.panel.selectTab(.changes)
        let tab = fixture.openTab(in: toolsPath)
        try await fixture.showPanelFollowing()
        let file = ProjectFileReference(host: .thisMac, path: "/tmp/elsewhere/clip.mp4", projectPath: toolsPath)

        fixture.store.filesPanelPreviewRequest = FilesPanelPreviewRequest(
            file: file, project: ProjectLocation(host: .thisMac, path: toolsPath), filesPanelID: tab.filesPanelID)
        try await fixture.waitUntil { fixture.panel.fileGroupPreview.file == file }

        #expect(fixture.inputs.isPanelShown)
        #expect(fixture.panel.tabGroups.groups.map(\.items) == [[.files, .changes, .file(file)]])
        #expect(fixture.panel.tabGroups.groups[0].selectedItem == .file(file))
        #expect(fixture.panel.tabGroups.groups[0].isPreview(file))
        #expect(fixture.panel.browser.project == ProjectLocation(host: .thisMac, path: toolsPath))
        try await fixture.waitUntil { fixture.panel.browser.tree?.rows.map(\.entry.name) == ["tool.sh"] }
    }

    @Test func aDisconnectedHostIsListedOnlyAfterItConnects() async throws {
        let fixture = try ProjectFilesFollowingFixture(folders: makeFolders())
        defer { fixture.close() }
        fixture.store.disconnectedRemoteHosts.setDisconnected(true, for: "devbox")
        fixture.inputs.previewedConversation = Conversation.fixture(projectPath: remotePath, host: .ssh("devbox"))
        try await fixture.showPanelFollowing()

        #expect(fixture.panel.browser.project == ProjectLocation(host: .ssh("devbox"), path: remotePath))
        #expect(fixture.panel.browser.isHostDisconnected)
        #expect(fixture.folders.requests.isEmpty)

        fixture.store.forgetDisconnection(from: "devbox")
        try await fixture.waitUntil { fixture.panel.browser.tree?.rows.map(\.entry.name) == ["main.go"] }
        #expect(!fixture.panel.browser.isHostDisconnected)
    }

    @Test func aTabShowsItsOwnOpenFileAgainAlsoAfterAnotherCLIReplacesTheOneInIt() async throws {
        let fixture = try ProjectFilesFollowingFixture(folders: makeFolders())
        defer { fixture.close() }
        let file = ProjectFileReference(host: .thisMac, path: appPath + "/App.swift", projectPath: appPath)
        let appTab = fixture.openTab(in: appPath)
        try await fixture.showPanelFollowing()
        fixture.panel.openFile(file, keepsOpen: true)
        fixture.openTab(in: toolsPath)
        try await fixture.waitUntil { fixture.panel.project?.path == toolsPath }
        #expect(!fixture.panel.tabGroups.hasOpenFiles)

        let replacement = fixture.makeTab(in: appPath)
        let index = try #require(fixture.store.terminalSessions.firstIndex { $0.id == appTab.id })
        fixture.store.replaceTerminal(at: index, with: replacement)
        try await fixture.settle()
        fixture.store.selectTerminal(replacement.id)
        try await fixture.waitUntil { fixture.panel.project?.path == appPath }

        #expect(fixture.panel.tabGroups.groups.flatMap(\.files) == [file])
    }

    @Test func closingTheSelectedTabShowsTheNextTabsOwnFiles() async throws {
        let fixture = try ProjectFilesFollowingFixture(folders: makeFolders())
        defer { fixture.close() }
        let file = ProjectFileReference(host: .thisMac, path: appPath + "/App.swift", projectPath: appPath)
        fixture.openTab(in: appPath)
        try await fixture.showPanelFollowing()
        let closingTab = fixture.openTab(in: appPath)
        try await fixture.settle()
        fixture.panel.openFile(file, keepsOpen: true)

        fixture.store.closeTerminal(closingTab.id)
        try await fixture.waitUntil { !fixture.panel.tabGroups.hasOpenFiles }

        #expect(fixture.panel.project?.path == appPath)
    }
}
