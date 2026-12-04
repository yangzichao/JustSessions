import Testing

@testable import JustSessions

@MainActor
struct FilesPanelChangesTabCountTests {
    @Test func changesNotReadYetShowNoCount() {
        #expect(FilesPanelTabStrip.changesTabCount(of: nil) == nil)
    }

    @Test func aRepositoryWithoutChangesShowsNoCount() {
        #expect(FilesPanelTabStrip.changesTabCount(of: FakeProjectChangesReader.changes([])) == nil)
    }

    @Test func changedFilesShowTheirCount() {
        #expect(FilesPanelTabStrip.changesTabCount(of: FakeProjectChangesReader.changes(["a.swift", "b.md"])) == 2)
    }
}
