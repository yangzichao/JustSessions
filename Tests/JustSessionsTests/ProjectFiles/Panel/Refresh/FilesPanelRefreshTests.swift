import Testing

@testable import JustSessions

@MainActor
struct FilesPanelRefreshTests {
    private typealias Setup = ProjectFilesPanelsSetup

    @Test func refreshingReadsTheListAndTheOpenFileAgain() async throws {
        let setup = Setup()
        setup.select(.init(), in: Setup.app)
        try await setup.open("README.md", in: Setup.app)
        let listReadCount = setup.folders.requests.count
        setup.textByPath.update { $0["/work/app/README.md"] = "new text" }

        FilesPanelRefresh(tabGroups: setup.panels.shown.tabGroups).read(setup.panels.shown)
        try await setup.waitUntilRead()

        #expect(setup.folders.requests.count > listReadCount)
        #expect(setup.shownText == .text("new text", isTruncated: false))
    }

    @Test func refreshingReadsTheShownDiffAgain() async throws {
        let setup = Setup()
        setup.select(.init(), in: Setup.app)
        try await setup.waitUntilRead()
        let panel = setup.panels.shown
        panel.selectTab(.changes)
        panel.changes.select(try #require(panel.changes.changes?.changes.first))
        try await ProjectFilesWaiting.until { setup.changesReader.diffReads == ["a.swift"] }
        let changesReadCount = setup.changesReader.changesReads.count

        FilesPanelRefresh(tabGroups: panel.tabGroups).read(panel)

        try await ProjectFilesWaiting.until { setup.changesReader.diffReads == ["a.swift", "a.swift"] }
        #expect(setup.changesReader.diffReads == ["a.swift", "a.swift"])
        #expect(setup.changesReader.changesReads.count == changesReadCount + 1)
    }
}
