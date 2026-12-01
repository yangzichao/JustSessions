import Testing

@testable import JustSessions

@MainActor
struct OpenProjectFilesTests {
    private func file(_ name: String) -> ProjectFileReference {
        ProjectFileReference(host: .thisMac, path: "/p/" + name, projectPath: "/p")
    }

    private func names(_ openFiles: OpenProjectFiles) -> [String] {
        openFiles.tabs.map { $0.file.name + ($0.isPreview ? " (preview)" : "") }
    }

    @Test func aFileOpensAsAPreviewThatTheNextFileReplaces() {
        let openFiles = OpenProjectFiles()

        openFiles.open(file("a.md"), keepsOpen: false)
        openFiles.open(file("b.md"), keepsOpen: false)

        #expect(names(openFiles) == ["b.md (preview)"])
        #expect(openFiles.selectedFile == file("b.md"))
    }

    @Test func aFileKeptOpenStaysWhenTheNextFileOpens() {
        let openFiles = OpenProjectFiles()

        openFiles.open(file("a.md"), keepsOpen: true)
        openFiles.open(file("b.md"), keepsOpen: false)
        openFiles.keepOpen(file("b.md"))
        openFiles.open(file("c.md"), keepsOpen: false)

        #expect(names(openFiles) == ["a.md", "b.md", "c.md (preview)"])
        #expect(openFiles.selectedFile == file("c.md"))
    }

    @Test func thePreviewIsReplacedInItsPlace() {
        let openFiles = OpenProjectFiles()
        openFiles.open(file("a.md"), keepsOpen: false)
        openFiles.open(file("b.md"), keepsOpen: true)

        openFiles.open(file("c.md"), keepsOpen: false)

        #expect(names(openFiles) == ["c.md (preview)", "b.md"])
    }

    @Test func openingAnOpenFileSelectsItsTabAndKeepsItOnlyWhenAsked() {
        let openFiles = OpenProjectFiles()
        openFiles.open(file("a.md"), keepsOpen: true)
        openFiles.open(file("b.md"), keepsOpen: false)

        openFiles.open(file("a.md"), keepsOpen: false)
        #expect(names(openFiles) == ["a.md", "b.md (preview)"])
        #expect(openFiles.selectedFile == file("a.md"))

        openFiles.open(file("b.md"), keepsOpen: true)
        #expect(names(openFiles) == ["a.md", "b.md"])
        #expect(openFiles.selectedFile == file("b.md"))
    }

    @Test func closingTheSelectedTabSelectsTheTabToItsRightOrElseToItsLeft() {
        let openFiles = OpenProjectFiles()
        for name in ["a.md", "b.md", "c.md"] { openFiles.open(file(name), keepsOpen: true) }
        openFiles.select(file("b.md"))

        openFiles.close(file("b.md"))
        #expect(openFiles.selectedFile == file("c.md"))

        openFiles.close(file("c.md"))
        #expect(openFiles.selectedFile == file("a.md"))

        openFiles.close(file("a.md"))
        #expect(openFiles.selectedFile == nil)
        #expect(openFiles.isEmpty)
    }

    @Test func closingAnotherTabKeepsTheSelection() {
        let openFiles = OpenProjectFiles()
        for name in ["a.md", "b.md"] { openFiles.open(file(name), keepsOpen: true) }

        openFiles.close(file("a.md"))

        #expect(names(openFiles) == ["b.md"])
        #expect(openFiles.selectedFile == file("b.md"))
    }

    @Test func closingOtherTabsAndTabsToTheRight() {
        let openFiles = OpenProjectFiles()
        for name in ["a.md", "b.md", "c.md", "d.md"] { openFiles.open(file(name), keepsOpen: true) }

        openFiles.closeTabs(after: file("b.md"))
        #expect(names(openFiles) == ["a.md", "b.md"])
        #expect(openFiles.selectedFile == file("b.md"))

        openFiles.closeOthers(than: file("a.md"))
        #expect(names(openFiles) == ["a.md"])
        #expect(openFiles.selectedFile == file("a.md"))

        openFiles.closeAll()
        #expect(openFiles.isEmpty)
        #expect(openFiles.selectedFile == nil)
    }

    @Test func closingTabsToTheRightKeepsASelectionOnTheLeft() {
        let openFiles = OpenProjectFiles()
        for name in ["a.md", "b.md", "c.md"] { openFiles.open(file(name), keepsOpen: true) }
        openFiles.select(file("a.md"))

        openFiles.closeTabs(after: file("b.md"))

        #expect(openFiles.selectedFile == file("a.md"))
    }
}
