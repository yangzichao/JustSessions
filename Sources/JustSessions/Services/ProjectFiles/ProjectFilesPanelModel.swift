import Foundation

@MainActor
final class ProjectFilesPanelModel {
    let browser: ProjectFileBrowser
    let preview: ProjectFilePreviewModel

    init(browser: ProjectFileBrowser = ProjectFileBrowser(), preview: ProjectFilePreviewModel = ProjectFilePreviewModel()) {
        self.browser = browser
        self.preview = preview
    }

    func follow(_ project: ProjectLocation, hostIsDisconnected: Bool) {
        guard project != browser.project else { return }
        preview.clear()
        browser.show(project, hostIsDisconnected: hostIsDisconnected)
    }

    func showFile(_ file: ProjectFileReference) {
        preview.show(file)
    }
}
