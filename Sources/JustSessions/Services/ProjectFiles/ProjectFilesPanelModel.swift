import Foundation

@MainActor
final class ProjectFilesPanelModel {
    let browser: ProjectFileBrowser
    let preview: ProjectFilePreviewModel
    let changes: ProjectChangesModel
    let openFiles = OpenProjectFiles()

    init(
        browser: ProjectFileBrowser = ProjectFileBrowser(), preview: ProjectFilePreviewModel = ProjectFilePreviewModel(),
        changes: ProjectChangesModel = ProjectChangesModel()
    ) {
        self.browser = browser
        self.preview = preview
        self.changes = changes
    }

    func follow(_ project: ProjectLocation, hostIsDisconnected: Bool) {
        guard project != browser.project else { return }
        openFiles.closeAll()
        preview.clear()
        browser.show(project, hostIsDisconnected: hostIsDisconnected)
        changes.show(project, hostIsDisconnected: hostIsDisconnected)
    }

    func setShown(_ isShown: Bool) {
        browser.setShown(isShown)
        changes.setShown(isShown)
    }

    func setHostDisconnected(_ isDisconnected: Bool) {
        browser.setHostDisconnected(isDisconnected)
        changes.setHostDisconnected(isDisconnected)
    }

    func openFile(_ file: ProjectFileReference, keepsOpen: Bool = false) {
        openFiles.open(file, keepsOpen: keepsOpen)
        showSelectedFile()
    }

    func selectFile(_ file: ProjectFileReference) {
        openFiles.select(file)
        showSelectedFile()
    }

    func closeFile(_ file: ProjectFileReference) {
        openFiles.close(file)
        showSelectedFile()
    }

    func closeFiles(otherThan file: ProjectFileReference) {
        openFiles.closeOthers(than: file)
        showSelectedFile()
    }

    func closeFiles(after file: ProjectFileReference) {
        openFiles.closeTabs(after: file)
        showSelectedFile()
    }

    func closeAllFiles() {
        openFiles.closeAll()
        showSelectedFile()
    }

    func show(_ request: FilesPanelPreviewRequest, hostIsDisconnected: Bool) {
        follow(request.project, hostIsDisconnected: hostIsDisconnected)
        openFile(request.file)
    }

    private func showSelectedFile() {
        if let selectedFile = openFiles.selectedFile {
            preview.show(selectedFile)
        } else {
            preview.clear()
        }
    }
}
