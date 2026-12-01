import CoreGraphics
import SwiftUI

struct FilesPanelTabDropFrames {
    var strips: [FilesPanelTabGroup.ID: CGRect] = [:]
    var contents: [FilesPanelTabGroup.ID: CGRect] = [:]
    var chips: [FilesPanelTabItem: CGRect] = [:]

    func target(
        for item: FilesPanelTabItem, at pointer: CGPoint, in groups: [FilesPanelTabGroup], canAddGroup: Bool, groupsAxis: Axis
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
        guard canAddGroup, isItsOwnGroup, group.items.count > 1, Self.newGroupArea(of: content, along: groupsAxis).contains(pointer)
        else { return nil }
        return .newGroup(after: group.id)
    }

    static func newGroupArea(of content: CGRect, along groupsAxis: Axis) -> CGRect {
        switch groupsAxis {
        case .vertical: CGRect(x: content.minX, y: content.midY, width: content.width, height: content.height / 2)
        case .horizontal: CGRect(x: content.midX, y: content.minY, width: content.width / 2, height: content.height)
        }
    }

    func insertionMarkX(for item: FilesPanelTabItem, in group: FilesPanelTabGroup, atIndexAmongOthers index: Int) -> CGFloat? {
        let others = group.items.filter { $0 != item }
        if others.indices.contains(index), let next = chips[others[index]] { return next.minX - 1 }
        if let last = others.last.flatMap({ chips[$0] }) { return last.maxX + 1 }
        return strips[group.id].map { $0.minX + 8 }
    }
}
