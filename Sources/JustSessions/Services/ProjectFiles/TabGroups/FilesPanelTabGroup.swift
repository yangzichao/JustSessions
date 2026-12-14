struct FilesPanelTabGroup: Identifiable, Equatable {
    typealias ID = Int

    let id: ID
    var items: [FilesPanelTabItem]
    var selectedItem: FilesPanelTabItem
    var previewFile: ProjectFileReference?

    var files: [ProjectFileReference] { items.compactMap(\.file) }
    var selectedFile: ProjectFileReference? { selectedItem.file }

    func looksLike(_ other: FilesPanelTabGroup) -> Bool {
        items == other.items && selectedItem == other.selectedItem && previewFile == other.previewFile
    }

    func isPreview(_ file: ProjectFileReference) -> Bool { previewFile == file }

    func filesAfter(_ file: ProjectFileReference) -> [ProjectFileReference] {
        guard let position = items.firstIndex(of: .file(file)) else { return [] }
        return items[(position + 1)...].compactMap(\.file)
    }

    mutating func remove(_ item: FilesPanelTabItem) {
        guard let index = items.firstIndex(of: item) else { return }
        items.remove(at: index)
        if let file = item.file, previewFile == file { previewFile = nil }
        if selectedItem == item, let successor = successor(ofItemRemovedAt: index, wasFile: item.file != nil) {
            selectedItem = successor
        }
    }

    private func successor(ofItemRemovedAt index: Int, wasFile: Bool) -> FilesPanelTabItem? {
        if wasFile {
            if let nearestFile = items[index...].first(where: { $0.file != nil }) ?? items[..<index].last(where: { $0.file != nil }) {
                return nearestFile
            }
            if items.contains(.files) { return .files }
        }
        return items.indices.contains(index) ? items[index] : items.last
    }
}
