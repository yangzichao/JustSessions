import Foundation

@testable import JustSessions

@MainActor
final class SSHProjectPanelSetup {
    static let projectPath = "/srv/app"
    static let sourceFolderPath = "/srv/app/src"
    static let notesPath = "/srv/app/notes.md"

    let host: SessionHost
    let folders = FakeProjectFolders([
        projectPath: [
            ProjectFileEntry(name: "notes.md", inFolder: projectPath, isFolder: false),
            ProjectFileEntry(name: "src", inFolder: projectPath, isFolder: true),
        ],
        sourceFolderPath: [],
    ])
    let changesReader = FakeProjectChangesReader()
    let previewReads = LockedValue<[String]>([])
    let previewContent: LockedValue<ProjectFilePreviewContent?>
    let panel: ProjectFilesPanelModel

    init(host: SessionHost = .ssh("devbox"), previewContent: ProjectFilePreviewContent? = .text("notes", isTruncated: false)) {
        self.host = host
        let reads = previewReads
        let content = LockedValue(previewContent)
        self.previewContent = content
        let loader = ProjectFilePreviewLoader { file in
            reads.update { $0.append(file.path) }
            guard let shown = content.value else { throw ProjectFolderListingError.noPermission(file.path) }
            return shown
        }
        changesReader.changesByProjectPath[Self.projectPath] = .success(
            FakeProjectChangesReader.changes(["notes.md"], repositoryPath: Self.projectPath))
        panel = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(lister: folders.lister, folderWatching: .off),
            makePreview: { ProjectFilePreviewModel(loader: loader, folderWatching: .off) },
            changes: ProjectChangesModel(reader: changesReader.reader, folderWatching: .off))
    }

    var preview: ProjectFilePreviewModel { panel.fileGroupPreview }

    var isReading: Bool {
        !panel.browser.loadingFolders.isEmpty || panel.changes.isLoading || preview.isLoading
    }

    func showProjectWithItsSourceFolderAndNotesOpen() async throws {
        panel.follow(ProjectLocation(host: host, path: Self.projectPath), hostIsDisconnected: false)
        panel.setShown(true)
        try await ProjectFilesWaiting.until { panel.browser.tree?.hasListedRoot == true }
        panel.browser.toggleFolder(Self.sourceFolderPath)
        panel.openFile(ProjectFileReference(host: host, path: Self.notesPath, projectPath: Self.projectPath), keepsOpen: true)
        try await waitUntilRead()
    }

    func waitUntilRead() async throws {
        try await ProjectFilesWaiting.until { !isReading && (preview.content != nil || preview.failure != nil) }
    }
}
