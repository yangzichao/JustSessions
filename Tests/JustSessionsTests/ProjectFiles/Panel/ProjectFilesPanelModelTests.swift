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
            browser: ProjectFileBrowser(folderWatching: .off), makePreview: { ProjectFilePreviewModel(folderWatching: .off) })
        panel.browser.setShown(true)

        panel.follow(ProjectLocation(host: .thisMac, path: firstProject.path), hostIsDisconnected: false)
        panel.openFile(ProjectFileReference(host: .thisMac, path: readme.path, projectPath: firstProject.path), keepsOpen: true)
        try await ProjectFilesWaiting.until { panel.fileGroupPreview.content != nil }
        panel.follow(ProjectLocation(host: .thisMac, path: secondProject.path), hostIsDisconnected: false)
        try await ProjectFilesWaiting.until { panel.browser.tree?.rows.map(\.entry.name) == ["main.swift"] }

        #expect(panel.tabGroups.groups.flatMap(\.files).isEmpty)
        #expect(panel.fileGroupPreview.file == nil)
        #expect(panel.fileGroupPreview.content == nil)
    }

    @Test func theShownPanelReadsTheProjectsChangesAlongWithItsFiles() async throws {
        let repository = try GitRepositoryFixture()
        defer { repository.delete() }
        try repository.write("a\n", to: "main.swift")
        try repository.commitAll()
        try repository.write("b\n", to: "main.swift")
        let panel = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off), makePreview: { ProjectFilePreviewModel(folderWatching: .off) },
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
            browser: ProjectFileBrowser(folderWatching: .off), makePreview: { ProjectFilePreviewModel(folderWatching: .off) })
        let location = ProjectLocation(host: .thisMac, path: project.path)
        let file = ProjectFileReference(host: .thisMac, path: notes.path, projectPath: project.path)

        panel.follow(location, hostIsDisconnected: false)
        panel.openFile(file)
        try await ProjectFilesWaiting.until { panel.fileGroupPreview.content == .text("notes", isTruncated: false) }
        panel.follow(location, hostIsDisconnected: false)

        #expect(panel.tabGroups.groups.flatMap(\.files) == [file])
        #expect(panel.fileGroupPreview.file == file)
        #expect(panel.fileGroupPreview.content == .text("notes", isTruncated: false))
    }

    @Test func thePreviewShowsTheSelectedTabsFileAndClosesWithTheLastTab() async throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let notes = try project.write("notes", to: "notes.txt")
        let todo = try project.write("todo", to: "todo.txt")
        let panel = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off), makePreview: { ProjectFilePreviewModel(folderWatching: .off) })
        let notesFile = ProjectFileReference(host: .thisMac, path: notes.path, projectPath: project.path)
        let todoFile = ProjectFileReference(host: .thisMac, path: todo.path, projectPath: project.path)
        panel.follow(ProjectLocation(host: .thisMac, path: project.path), hostIsDisconnected: false)

        panel.openFile(notesFile, keepsOpen: true)
        panel.openFile(todoFile)
        try await ProjectFilesWaiting.until { panel.fileGroupPreview.content == .text("todo", isTruncated: false) }
        panel.selectTab(.file(notesFile))
        try await ProjectFilesWaiting.until { panel.fileGroupPreview.content == .text("notes", isTruncated: false) }
        panel.closeFile(notesFile)
        #expect(panel.fileGroupPreview.file == todoFile)
        panel.closeFiles(inGroupOf: todoFile)

        #expect(panel.fileGroupPreview.file == nil)
        #expect(panel.tabGroups.groups.flatMap(\.files).isEmpty)
    }

    @Test func eachGroupShowsItsOwnFileAndAMovedFileShowsInItsNewGroup() async throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let notes = try project.write("notes", to: "notes.txt")
        let todo = try project.write("todo", to: "todo.txt")
        let panel = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off), makePreview: { ProjectFilePreviewModel(folderWatching: .off) })
        let notesFile = ProjectFileReference(host: .thisMac, path: notes.path, projectPath: project.path)
        let todoFile = ProjectFileReference(host: .thisMac, path: todo.path, projectPath: project.path)
        panel.follow(ProjectLocation(host: .thisMac, path: project.path), hostIsDisconnected: false)

        panel.openFile(notesFile, keepsOpen: true)
        panel.openFile(todoFile, keepsOpen: true)
        panel.moveTabToNewGroup(.file(todoFile))
        let upper = panel.tabGroups.groups[0].id
        let lower = panel.tabGroups.groups[1].id
        try await ProjectFilesWaiting.until {
            panel.preview(in: upper).content == .text("notes", isTruncated: false)
                && panel.preview(in: lower).content == .text("todo", isTruncated: false)
        }
        panel.selectTab(.files)
        #expect(panel.preview(in: upper).file == notesFile)

        panel.moveTab(.file(notesFile), toGroup: lower, atIndexAmongOthers: 0)

        #expect(panel.preview(in: upper).file == nil)
        #expect(panel.preview(in: lower).file == notesFile)
        #expect(panel.tabGroups.groups.map(\.files) == [[], [notesFile, todoFile]])
    }
}
