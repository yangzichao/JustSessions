import Foundation

@MainActor
final class ProjectFilesPanelModel {
    static let windowRereadSpacing: Duration = .seconds(5)

    let browser: ProjectFileBrowser
    let changes: ProjectChangesModel
    let tabGroups: FilesPanelTabGroups
    let scrollPlaces: FilesPanelScrollPlaces

    private let makePreview: @MainActor () -> ProjectFilePreviewModel
    private var previewsByGroup: [FilesPanelTabGroup.ID: ProjectFilePreviewModel] = [:]
    private var lastSSHRereadAt: ContinuousClock.Instant?

    init(
        browser: ProjectFileBrowser = ProjectFileBrowser(),
        makePreview: @escaping @MainActor () -> ProjectFilePreviewModel = { ProjectFilePreviewModel() },
        changes: ProjectChangesModel = ProjectChangesModel(),
        tabGroups: FilesPanelTabGroups = FilesPanelTabGroups(),
        scrollPlaces: FilesPanelScrollPlaces = FilesPanelScrollPlaces()
    ) {
        self.browser = browser
        self.makePreview = makePreview
        self.changes = changes
        self.tabGroups = tabGroups
        self.scrollPlaces = scrollPlaces
    }

    var project: ProjectLocation? { browser.project }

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
        scrollPlaces.forgetAll()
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

    func rereadSSHProject(after trigger: SSHProjectRereadTrigger, at now: ContinuousClock.Instant = .now) {
        guard let project = browser.project, project.host != .thisMac, browser.isShown, !browser.isHostDisconnected else { return }
        if trigger == .windowCameForward, let lastSSHRereadAt, lastSSHRereadAt.duration(to: now) < Self.windowRereadSpacing {
            return
        }
        lastSSHRereadAt = now
        browser.refresh()
        changes.refresh()
        for preview in previewsByGroup.values { preview.readAgainIfText() }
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

    func reloadShownFiles() {
        for group in tabGroups.groups where group.selectedFile != nil { preview(in: group.id).reload() }
    }

    func looksLike(_ other: ProjectFilesPanelModel) -> Bool {
        project == other.project
            && tabGroups.looksLike(other.tabGroups)
            && browser.tree?.expandedFolders == other.browser.tree?.expandedFolders
            && changes.selectedChange?.path == other.changes.selectedChange?.path
            && scrollPlaces.placesByContent == other.scrollPlaces.placesByContent
    }

    func makePausedCopy() -> ProjectFilesPanelModel {
        let copy = ProjectFilesPanelModel(
            browser: browser.makeHiddenCopy(), makePreview: makePreview, changes: changes.makeHiddenCopy(),
            tabGroups: tabGroups.makeCopy(), scrollPlaces: FilesPanelScrollPlaces(scrollPlaces.placesByContent))
        for (group, copiedGroup) in zip(tabGroups.groups, copy.tabGroups.groups) {
            copy.previewsByGroup[copiedGroup.id] = previewsByGroup[group.id]?.makePausedCopy()
        }
        return copy
    }

    func pause() {
        setShown(false)
        for preview in previewsByGroup.values { preview.pause() }
    }

    func resume(isShown: Bool, hostIsDisconnected: Bool) {
        setHostDisconnected(hostIsDisconnected)
        setShown(isShown)
        for preview in previewsByGroup.values { preview.resume(hostIsDisconnected: hostIsDisconnected) }
    }

    func close() {
        pause()
        for preview in previewsByGroup.values { preview.clear() }
        previewsByGroup = [:]
    }

    private func showSelectedFiles() {
        scrollPlaces.forgetFiles(otherThan: Set(tabGroups.groups.flatMap(\.files)))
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
