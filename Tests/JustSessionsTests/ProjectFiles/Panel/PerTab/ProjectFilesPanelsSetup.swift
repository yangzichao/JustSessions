import Foundation

@testable import JustSessions

@MainActor
final class ProjectFilesPanelsSetup {
    static let app = ProjectLocation(host: .thisMac, path: "/work/app")
    static let tools = ProjectLocation(host: .thisMac, path: "/work/tools")
    static let api = ProjectLocation(host: .ssh("devbox"), path: "/srv/api")
    static let appSourceFolder = "/work/app/src"

    let folders = FakeProjectFolders([
        app.path: [
            ProjectFileEntry(name: "README.md", inFolder: app.path, isFolder: false),
            ProjectFileEntry(name: "src", inFolder: app.path, isFolder: true),
        ],
        appSourceFolder: [ProjectFileEntry(name: "main.swift", inFolder: appSourceFolder, isFolder: false)],
        tools.path: [ProjectFileEntry(name: "tool.sh", inFolder: tools.path, isFolder: false)],
        api.path: [ProjectFileEntry(name: "main.go", inFolder: api.path, isFolder: false)],
    ])
    let changesReader = FakeProjectChangesReader()
    let textByPath = LockedValue<[String: String]>([:])
    let previewReads = LockedValue<[String]>([])
    let panels: ProjectFilesPanels

    init() {
        let textByPath = textByPath
        let previewReads = previewReads
        let loader = ProjectFilePreviewLoader { file in
            previewReads.update { $0.append(file.path) }
            return .text(textByPath.value[file.path] ?? file.name, isTruncated: false)
        }
        for project in [Self.app, Self.tools, Self.api] {
            changesReader.changesByProjectPath[project.path] = .success(
                FakeProjectChangesReader.changes(["a.swift", "b.swift"], repositoryPath: project.path))
        }
        panels = ProjectFilesPanels(
            firstPanel: ProjectFilesPanelModel(
                browser: ProjectFileBrowser(lister: folders.lister, folderWatching: .off),
                makePreview: { ProjectFilePreviewModel(loader: loader, folderWatching: .off) },
                changes: ProjectChangesModel(reader: changesReader.reader, folderWatching: .off)))
        panels.setShown(true)
    }

    var openFileNames: [String] { panels.shown.tabGroups.groups.flatMap(\.files).map(\.name) }
    var shownText: ProjectFilePreviewContent? { panels.shown.fileGroupPreview.content }

    func select(_ tabID: UUID, in project: ProjectLocation) {
        panels.follow(project, for: .tab(tabID), hostIsDisconnected: false)
    }

    func preview(aSessionIn project: ProjectLocation) {
        panels.follow(project, for: .previewedSession(project: project), hostIsDisconnected: false)
    }

    func file(_ name: String, in project: ProjectLocation) -> ProjectFileReference {
        ProjectFileReference(host: project.host, path: project.path + "/" + name, projectPath: project.path)
    }

    func open(_ name: String, in project: ProjectLocation, keepsOpen: Bool = true) async throws {
        panels.shown.openFile(file(name, in: project), keepsOpen: keepsOpen)
        try await waitUntilRead()
    }

    func waitUntilRead() async throws {
        try await ProjectFilesWaiting.until {
            let panel = panels.shown
            return panel.browser.loadingFolders.isEmpty && !panel.changes.isLoading && !panel.fileGroupPreview.isLoading
        }
    }
}
