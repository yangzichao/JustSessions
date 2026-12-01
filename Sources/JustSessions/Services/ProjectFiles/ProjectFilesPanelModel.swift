import Foundation

@MainActor
final class ProjectFilesPanelModel {
    let browser: ProjectFileBrowser
    let changes: ProjectChangesModel
    let tabGroups = FilesPanelTabGroups()

    private let makePreview: @MainActor () -> ProjectFilePreviewModel
    private var previewsByGroup: [FilesPanelTabGroup.ID: ProjectFilePreviewModel] = [:]

    init(
        browser: ProjectFileBrowser = ProjectFileBrowser(),
        makePreview: @escaping @MainActor () -> ProjectFilePreviewModel = { ProjectFilePreviewModel() },
        changes: ProjectChangesModel = ProjectChangesModel()
    ) {
        self.browser = browser
        self.makePreview = makePreview
        self.changes = changes
    }

    func preview(in groupID: FilesPanelTabGroup.ID) -> ProjectFilePreviewModel {
        if let preview = previewsByGroup[groupID] { return preview }
        let preview = makePreview()
        previewsByGroup[groupID] = preview
        return preview
    }

    var fileGroupPreview: ProjectFilePreviewModel { preview(in: tabGroups.fileGroup.id) }

    func follow(_ project: ProjectLocation, hostIsDisconnected: Bool) {
        guard project != browser.project else { return }
        tabGroups.closeAllFiles()
        showSelectedFiles()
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
        tabGroups.open(file, keepsOpen: keepsOpen)
        showSelectedFiles()
    }

    func selectTab(_ item: FilesPanelTabItem) {
        tabGroups.select(item)
        showSelectedFiles()
    }

    func closeFile(_ file: ProjectFileReference) {
        tabGroups.close(file)
        showSelectedFiles()
    }

    func closeFiles(otherThan file: ProjectFileReference) {
        tabGroups.closeFiles(otherThan: file)
        showSelectedFiles()
    }

    func closeFiles(after file: ProjectFileReference) {
        tabGroups.closeFiles(after: file)
        showSelectedFiles()
    }

    func closeFiles(inGroupOf file: ProjectFileReference) {
        tabGroups.closeFiles(inGroupOf: file)
        showSelectedFiles()
    }

    func moveTab(_ item: FilesPanelTabItem, toGroup groupID: FilesPanelTabGroup.ID, atIndexAmongOthers index: Int) {
        tabGroups.move(item, toGroup: groupID, atIndexAmongOthers: index)
        showSelectedFiles()
    }

    func moveTabToNewGroup(_ item: FilesPanelTabItem) {
        tabGroups.moveToNewGroup(item)
        showSelectedFiles()
    }

    func show(_ request: FilesPanelPreviewRequest, hostIsDisconnected: Bool) {
        follow(request.project, hostIsDisconnected: hostIsDisconnected)
        openFile(request.file)
    }

    private func showSelectedFiles() {
        let groupIDs = Set(tabGroups.groups.map(\.id))
        for (groupID, preview) in previewsByGroup where !groupIDs.contains(groupID) {
            preview.clear()
            previewsByGroup[groupID] = nil
        }
        for group in tabGroups.groups {
            if let selectedFile = group.selectedFile {
                preview(in: group.id).show(selectedFile)
            } else if let preview = previewsByGroup[group.id], let shownFile = preview.file, !group.files.contains(shownFile) {
                preview.clear()
            }
        }
    }
}
