import Foundation
import Testing

@testable import JustSessions

@MainActor
struct ProjectFilesPanelsTests {
    private typealias Setup = ProjectFilesPanelsSetup
    private let firstTab = UUID()
    private let secondTab = UUID()

    @Test func returningToATabShowsTheFilesItHadOpenAtOnce() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.open("README.md", in: Setup.app)
        try await setup.open("notes.txt", in: Setup.app)
        setup.panels.shown.selectTab(.file(setup.file("README.md", in: Setup.app)))
        try await setup.waitUntilRead()

        setup.select(secondTab, in: Setup.tools)
        #expect(setup.openFileNames.isEmpty)
        try await setup.open("tool.sh", in: Setup.tools)

        setup.select(firstTab, in: Setup.app)

        #expect(setup.openFileNames == ["README.md", "notes.txt"])
        #expect(setup.panels.shown.tabGroups.groups[0].selectedFile?.name == "README.md")
        #expect(setup.shownText == .text("README.md", isTruncated: false))
        #expect(setup.panels.shown.browser.tree?.hasListedRoot == true)

        setup.select(secondTab, in: Setup.tools)
        #expect(setup.openFileNames == ["tool.sh"])
    }

    @Test func tabsOfOneProjectEachKeepTheirOwnFiles() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.open("README.md", in: Setup.app)

        setup.select(secondTab, in: Setup.app)
        #expect(setup.openFileNames == ["README.md"])
        setup.panels.shown.closeFile(setup.file("README.md", in: Setup.app))
        try await setup.open("notes.txt", in: Setup.app)

        setup.select(firstTab, in: Setup.app)
        #expect(setup.openFileNames == ["README.md"])
        #expect(setup.shownText == .text("README.md", isTruncated: false))

        setup.select(secondTab, in: Setup.app)
        #expect(setup.openFileNames == ["notes.txt"])
    }

    @Test func switchingBetweenTabsThatLookAlikeKeepsThePanelAndReadsNothing() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.open("README.md", in: Setup.app)
        let panel = setup.panels.shown
        let readCounts = (setup.folders.requests.count, setup.changesReader.changesReads.count, setup.previewReads.value.count)

        for tab in [secondTab, firstTab, secondTab] {
            setup.select(tab, in: Setup.app)
            #expect(setup.panels.shown === panel)
        }
        try await setup.waitUntilRead()

        #expect(setup.folders.requests.count == readCounts.0)
        #expect(setup.changesReader.changesReads.count == readCounts.1)
        #expect(setup.previewReads.value.count == readCounts.2)
    }

    @Test func aTabKeepsItsTabGroupsExpandedFoldersSelectedChangeAndScrollPlaces() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.open("README.md", in: Setup.app)
        let panel = setup.panels.shown
        panel.moveTabToNewGroup(.changes)
        panel.browser.toggleFolder(Setup.appSourceFolder)
        let change = try #require(panel.changes.changes?.changes.last)
        panel.changes.select(change)
        let readme = setup.file("README.md", in: Setup.app)
        panel.scrollPlaces[.file(readme)] = .character(index: 1_200, offset: 3)
        try await setup.waitUntilRead()

        setup.select(secondTab, in: Setup.app)
        setup.panels.shown.browser.toggleFolder(Setup.appSourceFolder)
        setup.panels.shown.changes.clearSelection()
        setup.panels.shown.closeFile(readme)
        setup.panels.shown.moveTab(.changes, toGroup: setup.panels.shown.tabGroups.groups[0].id, atIndexAmongOthers: 0)
        setup.select(firstTab, in: Setup.app)
        try await setup.waitUntilRead()

        let returned = setup.panels.shown
        #expect(returned.tabGroups.groups.map(\.items) == [[.files, .file(readme)], [.changes]])
        #expect(returned.browser.tree?.isExpanded(Setup.appSourceFolder) == true)
        #expect(returned.changes.selectedChange?.path == change.path)
        #expect(returned.scrollPlaces[.file(readme)] == .character(index: 1_200, offset: 3))
    }

    @Test func aFileThatChangedMeanwhileReadsAgainWhenItsTabReturns() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.api)
        try await setup.open("main.go", in: Setup.api)
        setup.select(secondTab, in: Setup.tools)
        setup.textByPath.update { $0["/srv/api/main.go"] = "package main" }

        setup.select(firstTab, in: Setup.api)
        #expect(setup.shownText == .text("main.go", isTruncated: false))
        try await ProjectFilesWaiting.until { setup.shownText == .text("package main", isTruncated: false) }

        #expect(setup.shownText == .text("package main", isTruncated: false))
    }

    @Test func aTabOnADisconnectedHostKeepsItsFileWithoutReadingIt() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.api)
        try await setup.open("main.go", in: Setup.api)
        setup.select(secondTab, in: Setup.tools)
        try await setup.waitUntilRead()
        let readCount = setup.previewReads.value.count

        setup.panels.follow(Setup.api, for: .tab(firstTab), hostIsDisconnected: true)
        try await setup.waitUntilRead()

        #expect(setup.panels.shown.browser.isHostDisconnected)
        #expect(setup.shownText == .text("main.go", isTruncated: false))
        #expect(setup.previewReads.value.count == readCount)
    }

    @Test func aPanelThatIsNotShownReadsNothing() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.waitUntilRead()
        let hiddenPanel = setup.panels.shown
        setup.select(secondTab, in: Setup.tools)
        try await setup.waitUntilRead()
        let requestCount = setup.folders.requests.count

        hiddenPanel.browser.refresh()
        hiddenPanel.changes.refresh()

        #expect(setup.folders.requests.count == requestCount)
        #expect(!hiddenPanel.changes.isLoading)
    }

    @Test func aClosedTabsFilesAreForgotten() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.open("README.md", in: Setup.app)
        let closedTabsPanel = setup.panels.shown
        setup.select(secondTab, in: Setup.tools)

        setup.panels.closePanels(ofTabsOtherThan: [secondTab])

        #expect(closedTabsPanel.preview(in: closedTabsPanel.tabGroups.groups[0].id).file == nil)
        setup.select(firstTab, in: Setup.app)
        #expect(setup.openFileNames.isEmpty)
    }

    @Test func closingTheShownTabKeepsItsFilesForAnotherNewTabInItsProjectOnly() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.open("README.md", in: Setup.app)

        setup.panels.closePanels(ofTabsOtherThan: [])
        #expect(setup.openFileNames == ["README.md"])
        setup.select(secondTab, in: Setup.app)
        #expect(setup.openFileNames == ["README.md"])

        setup.panels.closePanels(ofTabsOtherThan: [])
        setup.select(UUID(), in: Setup.tools)
        #expect(setup.openFileNames.isEmpty)
    }

    @Test func previewingASessionKeepsWhatShowsInItsProjectAndLeavesTheTabsFilesAlone() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.open("README.md", in: Setup.app)

        setup.preview(aSessionIn: Setup.app)
        #expect(setup.openFileNames == ["README.md"])
        try await setup.open("notes.txt", in: Setup.app)
        setup.preview(aSessionIn: Setup.tools)
        #expect(setup.openFileNames.isEmpty)
        setup.preview(aSessionIn: Setup.app)
        #expect(setup.openFileNames == ["README.md", "notes.txt"])

        setup.select(firstTab, in: Setup.app)
        #expect(setup.openFileNames == ["README.md"])
    }

    @Test func aFileAskedForInATabOpensInThatTabsPanel() async throws {
        let setup = Setup()
        setup.select(firstTab, in: Setup.app)
        try await setup.open("README.md", in: Setup.app)
        setup.select(secondTab, in: Setup.tools)

        setup.panels.show(
            FilesPanelPreviewRequest(file: setup.file("notes.txt", in: Setup.app), project: Setup.app, filesPanelID: firstTab),
            hostIsDisconnected: false)

        #expect(setup.openFileNames == ["README.md", "notes.txt"])
        setup.select(secondTab, in: Setup.tools)
        #expect(setup.openFileNames.isEmpty)
    }
}
