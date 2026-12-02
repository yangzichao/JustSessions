import CoreGraphics

struct FilesPanelTabDropFrames {
    var strips: [FilesPanelTabGroup.ID: CGRect] = [:]
    var contents: [FilesPanelTabGroup.ID: CGRect] = [:]
    var chips: [FilesPanelTabItem: CGRect] = [:]

    func target(
        for item: FilesPanelTabItem, at pointer: CGPoint, in groups: [FilesPanelTabGroup], canAddGroup: Bool
    ) -> FilesPanelTabDropTarget? {
        if let group = groups.first(where: { strips[$0.id]?.contains(pointer) == true }) {
            let others = group.items.filter { $0 != item }
            let index = others.filter { other in chips[other].map { $0.midX < pointer.x } ?? false }.count
            return .insert(groupID: group.id, indexAmongOthers: index)
        }
        guard let group = groups.first(where: { contents[$0.id]?.contains(pointer) == true }), let content = contents[group.id]
        else { return nil }
        let isItsOwnGroup = group.items.contains(item)
        if groups.count > 1 { return isItsOwnGroup ? nil : .intoGroup(group.id) }
        guard canAddGroup, isItsOwnGroup, group.items.count > 1, pointer.y > content.midY else { return nil }
        return .newGroup(below: group.id)
    }

    func insertionMarkX(for item: FilesPanelTabItem, in group: FilesPanelTabGroup, atIndexAmongOthers index: Int) -> CGFloat? {
        let others = group.items.filter { $0 != item }
        if others.indices.contains(index), let next = chips[others[index]] { return next.minX - 1 }
        if let last = others.last.flatMap({ chips[$0] }) { return last.maxX + 1 }
        return strips[group.id].map { $0.minX + 8 }
    }
}
