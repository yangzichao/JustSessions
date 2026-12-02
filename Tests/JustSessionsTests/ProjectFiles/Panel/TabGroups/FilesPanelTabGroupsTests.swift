import Testing

@testable import JustSessions

@MainActor
struct FilesPanelTabGroupsTests {
    private func file(_ name: String) -> ProjectFileReference {
        ProjectFileReference(host: .thisMac, path: "/p/" + name, projectPath: "/p")
    }

    private func names(_ group: FilesPanelTabGroup) -> [String] {
        group.items.map { item in
            switch item {
            case .files: "Files"
            case .changes: "Changes"
            case .file(let file): file.name + (group.isPreview(file) ? " (preview)" : "")
            }
        }
    }

    private func names(_ tabGroups: FilesPanelTabGroups) -> [[String]] {
        tabGroups.groups.map(names)
    }

    @Test func aFileOpensAsAPreviewThatTheNextFileReplaces() {
        let tabGroups = FilesPanelTabGroups()

        tabGroups.open(file("a.md"), keepsOpen: false)
        tabGroups.open(file("b.md"), keepsOpen: false)

        #expect(names(tabGroups) == [["Files", "Changes", "b.md (preview)"]])
        #expect(tabGroups.groups[0].selectedItem == .file(file("b.md")))
    }

    @Test func aFileKeptOpenStaysWhenTheNextFileOpens() {
        let tabGroups = FilesPanelTabGroups()

        tabGroups.open(file("a.md"), keepsOpen: true)
        tabGroups.open(file("b.md"), keepsOpen: false)
        tabGroups.keepOpen(file("b.md"))
        tabGroups.open(file("c.md"), keepsOpen: false)

        #expect(names(tabGroups) == [["Files", "Changes", "a.md", "b.md", "c.md (preview)"]])
        #expect(tabGroups.groups[0].selectedFile == file("c.md"))
    }

    @Test func thePreviewIsReplacedInItsPlace() {
        let tabGroups = FilesPanelTabGroups()
        tabGroups.open(file("a.md"), keepsOpen: false)
        tabGroups.open(file("b.md"), keepsOpen: true)

        tabGroups.open(file("c.md"), keepsOpen: false)

        #expect(names(tabGroups) == [["Files", "Changes", "c.md (preview)", "b.md"]])
    }

    @Test func openingAnOpenFileSelectsItsTabAndKeepsItOnlyWhenAsked() {
        let tabGroups = FilesPanelTabGroups()
        tabGroups.open(file("a.md"), keepsOpen: true)
        tabGroups.open(file("b.md"), keepsOpen: false)

        tabGroups.open(file("a.md"), keepsOpen: false)
        #expect(names(tabGroups) == [["Files", "Changes", "a.md", "b.md (preview)"]])
        #expect(tabGroups.groups[0].selectedFile == file("a.md"))

        tabGroups.open(file("b.md"), keepsOpen: true)
        #expect(names(tabGroups) == [["Files", "Changes", "a.md", "b.md"]])
        #expect(tabGroups.groups[0].selectedFile == file("b.md"))
    }

    @Test func closingTheSelectedTabSelectsTheFileToItsRightOrElseToItsLeftOrElseFiles() {
        let tabGroups = FilesPanelTabGroups()
        for name in ["a.md", "b.md", "c.md"] { tabGroups.open(file(name), keepsOpen: true) }
        tabGroups.select(.file(file("b.md")))

        tabGroups.close(file("b.md"))
        #expect(tabGroups.groups[0].selectedFile == file("c.md"))

        tabGroups.close(file("c.md"))
        #expect(tabGroups.groups[0].selectedFile == file("a.md"))

        tabGroups.close(file("a.md"))
        #expect(tabGroups.groups[0].selectedItem == .files)
        #expect(names(tabGroups) == [["Files", "Changes"]])
    }

    @Test func aClosedFileHandsTheSelectionToAnotherFileEvenAcrossFilesAndChanges() {
        let tabGroups = FilesPanelTabGroups()
        for name in ["a.md", "b.md"] { tabGroups.open(file(name), keepsOpen: true) }
        tabGroups.move(.file(file("a.md")), toGroup: tabGroups.groups[0].id, atIndexAmongOthers: 0)
        tabGroups.select(.file(file("b.md")))

        tabGroups.close(file("b.md"))

        #expect(tabGroups.groups[0].selectedFile == file("a.md"))
    }

    @Test func closingAllTabsInAGroupWithFilesShowsFiles() {
        let tabGroups = FilesPanelTabGroups()
        for name in ["a.md", "b.md"] { tabGroups.open(file(name), keepsOpen: true) }

        tabGroups.closeFiles(inGroupOf: file("a.md"))

        #expect(tabGroups.groups[0].selectedItem == .files)
    }

    @Test func closingAnotherTabKeepsTheSelection() {
        let tabGroups = FilesPanelTabGroups()
        for name in ["a.md", "b.md"] { tabGroups.open(file(name), keepsOpen: true) }

        tabGroups.close(file("a.md"))

        #expect(names(tabGroups) == [["Files", "Changes", "b.md"]])
        #expect(tabGroups.groups[0].selectedFile == file("b.md"))
    }

    @Test func closingOtherTabsAndTabsToTheRightLeavesFilesAndChanges() {
        let tabGroups = FilesPanelTabGroups()
        for name in ["a.md", "b.md", "c.md", "d.md"] { tabGroups.open(file(name), keepsOpen: true) }

        tabGroups.closeFiles(after: file("b.md"))
        #expect(names(tabGroups) == [["Files", "Changes", "a.md", "b.md"]])
        #expect(tabGroups.groups[0].selectedFile == file("b.md"))

        tabGroups.closeFiles(otherThan: file("a.md"))
        #expect(names(tabGroups) == [["Files", "Changes", "a.md"]])
        #expect(tabGroups.groups[0].selectedFile == file("a.md"))

        tabGroups.closeFiles(inGroupOf: file("a.md"))
        #expect(names(tabGroups) == [["Files", "Changes"]])
    }

    @Test func closingTabsToTheRightKeepsASelectionOnTheLeft() {
        let tabGroups = FilesPanelTabGroups()
        for name in ["a.md", "b.md", "c.md"] { tabGroups.open(file(name), keepsOpen: true) }
        tabGroups.select(.file(file("a.md")))

        tabGroups.closeFiles(after: file("b.md"))

        #expect(tabGroups.groups[0].selectedFile == file("a.md"))
    }

    @Test func aTabMovesAlongItsStripAndStaysAPreview() {
        let tabGroups = FilesPanelTabGroups()
        tabGroups.open(file("a.md"), keepsOpen: false)

        tabGroups.move(.file(file("a.md")), toGroup: tabGroups.groups[0].id, atIndexAmongOthers: 0)
        tabGroups.move(.changes, toGroup: tabGroups.groups[0].id, atIndexAmongOthers: 2)

        #expect(names(tabGroups) == [["a.md (preview)", "Files", "Changes"]])
        #expect(tabGroups.groups[0].selectedItem == .changes)
    }

    @Test func splittingDownMovesATabIntoAGroupBelowAndFilesOpenWhereTheLastFileWas() {
        let tabGroups = FilesPanelTabGroups()
        tabGroups.open(file("a.md"), keepsOpen: false)

        tabGroups.moveToNewGroup(.file(file("a.md")))
        tabGroups.select(.files)
        tabGroups.open(file("b.md"), keepsOpen: false)

        #expect(names(tabGroups) == [["Files", "Changes"], ["a.md", "b.md (preview)"]])
        #expect(tabGroups.groups[0].selectedItem == .files)
        #expect(tabGroups.groups[1].selectedFile == file("b.md"))
        #expect(!tabGroups.canAddGroup)
    }

    @Test func aGroupCanSplitOnlyWithTwoOrMoreTabsAndOnlyIntoTwoGroups() {
        let tabGroups = FilesPanelTabGroups()
        tabGroups.moveToNewGroup(.changes)
        tabGroups.open(file("a.md"), keepsOpen: true)

        tabGroups.moveToNewGroup(.files)

        #expect(names(tabGroups) == [["Files", "a.md"], ["Changes"]])
    }

    @Test func movingTheLastTabOutOfAGroupClosesItAndClosingAGroupsLastFileToo() {
        let tabGroups = FilesPanelTabGroups()
        tabGroups.moveToNewGroup(.changes)

        tabGroups.move(.changes, toGroup: tabGroups.groups[0].id, atIndexAmongOthers: .max)
        #expect(names(tabGroups) == [["Files", "Changes"]])

        tabGroups.open(file("a.md"), keepsOpen: true)
        tabGroups.moveToNewGroup(.file(file("a.md")))
        tabGroups.close(file("a.md"))
        #expect(names(tabGroups) == [["Files", "Changes"]])
    }

    @Test func aFileMovedToTheOtherGroupIsKeptOpenAndShownThere() {
        let tabGroups = FilesPanelTabGroups()
        tabGroups.moveToNewGroup(.changes)
        tabGroups.open(file("a.md"), keepsOpen: false)

        tabGroups.move(.file(file("a.md")), toGroup: tabGroups.groups[1].id, atIndexAmongOthers: 0)

        #expect(names(tabGroups) == [["Files"], ["a.md", "Changes"]])
        #expect(tabGroups.groups[0].selectedItem == .files)
        #expect(tabGroups.groups[1].selectedFile == file("a.md"))
        #expect(tabGroups.fileGroup.id == tabGroups.groups[1].id)
    }

    @Test func followingAnotherProjectClosesEveryFileAndOpensFilesNextToTheFilesTab() {
        let tabGroups = FilesPanelTabGroups()
        tabGroups.moveToNewGroup(.changes)
        tabGroups.open(file("a.md"), keepsOpen: true)
        tabGroups.move(.file(file("a.md")), toGroup: tabGroups.groups[1].id, atIndexAmongOthers: 0)

        tabGroups.closeAllFiles()
        tabGroups.open(file("b.md"), keepsOpen: false)

        #expect(names(tabGroups) == [["Files", "b.md (preview)"], ["Changes"]])
    }

    @Test func theArrangementOfFilesAndChangesIsRestoredOnceAndOnlyBeforeAFileOpens() {
        let arrangement = FilesPanelTabArrangement(groups: [
            .init(tabs: [.changes], selectedTab: .changes), .init(tabs: [.files], selectedTab: nil),
        ])
        let tabGroups = FilesPanelTabGroups()

        tabGroups.restoreOnce(arrangement)
        tabGroups.restoreOnce(.standard)

        #expect(names(tabGroups) == [["Changes"], ["Files"]])
        #expect(
            tabGroups.arrangement
                == FilesPanelTabArrangement(groups: [
                    .init(tabs: [.changes], selectedTab: .changes), .init(tabs: [.files], selectedTab: .files),
                ]))

        let withAFileOpen = FilesPanelTabGroups()
        withAFileOpen.open(file("a.md"), keepsOpen: true)
        withAFileOpen.restoreOnce(arrangement)
        #expect(names(withAFileOpen) == [["Files", "Changes", "a.md"]])
    }
}
