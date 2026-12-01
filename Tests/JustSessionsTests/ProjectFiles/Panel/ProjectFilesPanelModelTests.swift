import Foundation
import Testing

@testable import JustSessions

@MainActor
struct ProjectFilesPanelModelTests {
    @Test func followingAnotherProjectClosesTheOpenFilesAndListsTheNewProject() async throws {
        let firstProject = try ProjectFilesFixture()
        let secondProject = try ProjectFilesFixture()
        defer {
            firstProject.remove()
            secondProject.remove()
        }
        let readme = try firstProject.write("# First", to: "README.md")
        try secondProject.write("", to: "main.swift")
        let panel = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off), preview: ProjectFilePreviewModel(folderWatching: .off))
        panel.browser.setShown(true)

        panel.follow(ProjectLocation(host: .thisMac, path: firstProject.path), hostIsDisconnected: false)
        panel.openFile(ProjectFileReference(host: .thisMac, path: readme.path, projectPath: firstProject.path), keepsOpen: true)
        try await ProjectFilesWaiting.until { panel.preview.content != nil }
        panel.follow(ProjectLocation(host: .thisMac, path: secondProject.path), hostIsDisconnected: false)
        try await ProjectFilesWaiting.until { panel.browser.tree?.rows.map(\.entry.name) == ["main.swift"] }

        #expect(panel.openFiles.isEmpty)
        #expect(panel.preview.file == nil)
        #expect(panel.preview.content == nil)
    }

    @Test func theShownPanelReadsTheProjectsChangesAlongWithItsFiles() async throws {
        let repository = try GitRepositoryFixture()
        defer { repository.delete() }
        try repository.write("a\n", to: "main.swift")
        try repository.commitAll()
        try repository.write("b\n", to: "main.swift")
        let panel = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off), preview: ProjectFilePreviewModel(folderWatching: .off),
            changes: ProjectChangesModel(folderWatching: .off))

        panel.follow(ProjectLocation(host: .thisMac, path: repository.folder.path), hostIsDisconnected: false)
        #expect(panel.changes.changes == nil)
        panel.setShown(true)
        try await ProjectFilesWaiting.until { panel.changes.changes != nil && panel.browser.tree?.hasListedRoot == true }

        #expect(panel.changes.changes?.changes.map(\.path) == ["main.swift"])
        #expect(panel.browser.tree?.rows.map(\.entry.name) == ["main.swift"])
    }

    @Test func followingTheShownProjectAgainKeepsTheOpenFile() async throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let notes = try project.write("notes", to: "notes.txt")
        let panel = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off), preview: ProjectFilePreviewModel(folderWatching: .off))
        let location = ProjectLocation(host: .thisMac, path: project.path)
        let file = ProjectFileReference(host: .thisMac, path: notes.path, projectPath: project.path)

        panel.follow(location, hostIsDisconnected: false)
        panel.openFile(file)
        try await ProjectFilesWaiting.until { panel.preview.content == .text("notes", isTruncated: false) }
        panel.follow(location, hostIsDisconnected: false)

        #expect(panel.openFiles.tabs.map(\.file) == [file])
        #expect(panel.preview.file == file)
        #expect(panel.preview.content == .text("notes", isTruncated: false))
    }

    @Test func thePreviewShowsTheSelectedTabsFileAndClosesWithTheLastTab() async throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let notes = try project.write("notes", to: "notes.txt")
        let todo = try project.write("todo", to: "todo.txt")
        let panel = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off), preview: ProjectFilePreviewModel(folderWatching: .off))
        let notesFile = ProjectFileReference(host: .thisMac, path: notes.path, projectPath: project.path)
        let todoFile = ProjectFileReference(host: .thisMac, path: todo.path, projectPath: project.path)
        panel.follow(ProjectLocation(host: .thisMac, path: project.path), hostIsDisconnected: false)

        panel.openFile(notesFile, keepsOpen: true)
        panel.openFile(todoFile)
        try await ProjectFilesWaiting.until { panel.preview.content == .text("todo", isTruncated: false) }
        panel.selectFile(notesFile)
        try await ProjectFilesWaiting.until { panel.preview.content == .text("notes", isTruncated: false) }
        panel.closeFile(notesFile)
        #expect(panel.preview.file == todoFile)
        panel.closeAllFiles()

        #expect(panel.preview.file == nil)
        #expect(panel.openFiles.isEmpty)
    }
}
