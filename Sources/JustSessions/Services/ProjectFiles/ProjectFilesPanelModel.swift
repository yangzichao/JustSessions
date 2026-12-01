import Foundation

@MainActor
final class ProjectFilesPanelModel {
    let browser: ProjectFileBrowser
    let preview: ProjectFilePreviewModel
    let changes: ProjectChangesModel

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

    func showFile(_ file: ProjectFileReference) {
        preview.show(file)
    }

    func show(_ request: FilesPanelPreviewRequest, hostIsDisconnected: Bool) {
        follow(request.project, hostIsDisconnected: hostIsDisconnected)
        showFile(request.file)
    }
}
