import Observation

@MainActor
@Observable
final class FilesPanelTabGroups {
    nonisolated static let maximumGroupCount = 2
    private static var nextGroupIDAmongAllTabs: FilesPanelTabGroup.ID = 0

    private(set) var groups: [FilesPanelTabGroup] = []
    private var lastFileGroupID: FilesPanelTabGroup.ID?
    @ObservationIgnored private var hasRestoredArrangement = false

    init(arrangement: FilesPanelTabArrangement = .standard) {
        groups = makeGroups(from: arrangement)
    }

    private init(copying original: FilesPanelTabGroups) {
        groups = original.groups.map { group in
            FilesPanelTabGroup(
                id: takeGroupID(), items: group.items, selectedItem: group.selectedItem, previewFile: group.previewFile)
        }
        hasRestoredArrangement = true
        if let lastFileGroupIndex = original.groups.firstIndex(where: { $0.id == original.lastFileGroupID }) {
            lastFileGroupID = groups[lastFileGroupIndex].id
        }
    }

    func makeCopy() -> FilesPanelTabGroups { FilesPanelTabGroups(copying: self) }

    func looksLike(_ other: FilesPanelTabGroups) -> Bool {
        groups.count == other.groups.count
            && zip(groups, other.groups).allSatisfy { group, otherGroup in group.looksLike(otherGroup) }
            && groups.firstIndex { $0.id == fileGroup.id } == other.groups.firstIndex { $0.id == other.fileGroup.id }
    }

    var hasOpenFiles: Bool { groups.contains { !$0.files.isEmpty } }

    var canAddGroup: Bool { groups.count < Self.maximumGroupCount }

    var fileGroup: FilesPanelTabGroup {
        groups.first { $0.id == lastFileGroupID } ?? groups.first { $0.items.contains(.files) } ?? groups[0]
    }

    var arrangement: FilesPanelTabArrangement {
        FilesPanelTabArrangement(
            groups: groups.compactMap { group in
                let tabs = group.items.compactMap(FilesPanelTabArrangement.FixedTab.init)
                guard !tabs.isEmpty else { return nil }
                return FilesPanelTabArrangement.Group(tabs: tabs, selectedTab: FilesPanelTabArrangement.FixedTab(group.selectedItem))
            })
    }

    func isShown(_ item: FilesPanelTabItem) -> Bool {
        groups.contains { $0.selectedItem == item }
    }

    func restoreOnce(_ arrangement: FilesPanelTabArrangement) {
        guard !hasRestoredArrangement else { return }
        hasRestoredArrangement = true
        guard groups.allSatisfy({ $0.files.isEmpty }) else { return }
        groups = makeGroups(from: arrangement)
        lastFileGroupID = nil
    }

    func open(_ file: ProjectFileReference, keepsOpen: Bool) {
        let item = FilesPanelTabItem.file(file)
        if let index = index(ofGroupContaining: item) {
            groups[index].selectedItem = item
            if keepsOpen, groups[index].isPreview(file) { groups[index].previewFile = nil }
            lastFileGroupID = groups[index].id
            return
        }
        guard let index = groups.firstIndex(where: { $0.id == fileGroup.id }) else { return }
        if !keepsOpen, let previewFile = groups[index].previewFile,
            let previewIndex = groups[index].items.firstIndex(of: .file(previewFile))
        {
            groups[index].items[previewIndex] = item
        } else {
            groups[index].items.append(item)
        }
        if !keepsOpen { groups[index].previewFile = file }
        groups[index].selectedItem = item
        lastFileGroupID = groups[index].id
    }

    func keepOpen(_ file: ProjectFileReference) {
        for index in groups.indices where groups[index].isPreview(file) {
            groups[index].previewFile = nil
        }
    }

    func select(_ item: FilesPanelTabItem) {
        guard let index = index(ofGroupContaining: item) else { return }
        groups[index].selectedItem = item
        if item.file != nil { lastFileGroupID = groups[index].id }
    }

    func close(_ file: ProjectFileReference) {
        guard let index = index(ofGroupContaining: .file(file)) else { return }
        groups[index].remove(.file(file))
        removeEmptyGroups()
    }

    func closeFiles(otherThan file: ProjectFileReference) {
        guard let index = index(ofGroupContaining: .file(file)) else { return }
        for other in groups[index].files where other != file {
            groups[index].remove(.file(other))
        }
        groups[index].selectedItem = .file(file)
    }

    func closeFiles(after file: ProjectFileReference) {
        guard let index = index(ofGroupContaining: .file(file)) else { return }
        let laterFiles = groups[index].filesAfter(file)
        let closesSelectedFile = groups[index].selectedFile.map(laterFiles.contains) ?? false
        for laterFile in laterFiles {
            groups[index].remove(.file(laterFile))
        }
        if closesSelectedFile { groups[index].selectedItem = .file(file) }
    }

    func closeFiles(inGroupOf file: ProjectFileReference) {
        guard let index = index(ofGroupContaining: .file(file)) else { return }
        for openFile in groups[index].files {
            groups[index].remove(.file(openFile))
        }
        removeEmptyGroups()
    }

    func closeAllFiles() {
        for index in groups.indices {
            for openFile in groups[index].files {
                groups[index].remove(.file(openFile))
            }
        }
        removeEmptyGroups()
        lastFileGroupID = nil
    }

    func move(_ item: FilesPanelTabItem, toGroup groupID: FilesPanelTabGroup.ID, atIndexAmongOthers insertionIndex: Int) {
        guard let sourceIndex = index(ofGroupContaining: item), groups.contains(where: { $0.id == groupID }) else { return }
        let staysInItsGroup = groups[sourceIndex].id == groupID
        let wasPreview = item.file.map(groups[sourceIndex].isPreview) ?? false
        groups[sourceIndex].remove(item)
        guard let destinationIndex = groups.firstIndex(where: { $0.id == groupID }) else { return }
        groups[destinationIndex].items.insert(item, at: min(max(insertionIndex, 0), groups[destinationIndex].items.count))
        groups[destinationIndex].selectedItem = item
        if staysInItsGroup, wasPreview { groups[destinationIndex].previewFile = item.file }
        if item.file != nil { lastFileGroupID = groupID }
        removeEmptyGroups()
    }

    func moveToNewGroup(_ item: FilesPanelTabItem) {
        guard canAddGroup, let sourceIndex = index(ofGroupContaining: item), groups[sourceIndex].items.count > 1 else { return }
        groups[sourceIndex].remove(item)
        let group = FilesPanelTabGroup(id: takeGroupID(), items: [item], selectedItem: item)
        groups.insert(group, at: sourceIndex + 1)
        if item.file != nil { lastFileGroupID = group.id }
    }

    private func index(ofGroupContaining item: FilesPanelTabItem) -> Int? {
        groups.firstIndex { $0.items.contains(item) }
    }

    private func removeEmptyGroups() {
        groups.removeAll { $0.items.isEmpty }
    }

    private func takeGroupID() -> FilesPanelTabGroup.ID {
        defer { Self.nextGroupIDAmongAllTabs += 1 }
        return Self.nextGroupIDAmongAllTabs
    }

    private func makeGroups(from arrangement: FilesPanelTabArrangement) -> [FilesPanelTabGroup] {
        let valid = arrangement.isValid ? arrangement : .standard
        return valid.groups.map { group in
            let items = group.tabs.map(\.item)
            return FilesPanelTabGroup(id: takeGroupID(), items: items, selectedItem: group.selectedTab?.item ?? items[0])
        }
    }
}
