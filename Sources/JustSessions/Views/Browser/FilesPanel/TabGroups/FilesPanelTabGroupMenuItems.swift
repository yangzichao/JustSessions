import SwiftUI

struct FilesPanelTabGroupMenuItems: View {
    let item: FilesPanelTabItem
    let model: ProjectFilesPanelModel

    @Environment(\.filesPanelPosition) private var panelPosition

    var body: some View {
        let groups = model.tabGroups.groups
        let isSideBySide = panelPosition.splitAxis == .horizontal
        if let groupIndex = groups.firstIndex(where: { $0.items.contains(item) }) {
            if model.tabGroups.canAddGroup {
                Button(
                    isSideBySide ? "Split Right" : "Split Down",
                    systemImage: isSideBySide ? "rectangle.split.2x1" : "rectangle.split.1x2"
                ) {
                    model.moveTabToNewGroup(item)
                }
                .disabled(groups[groupIndex].items.count < 2)
            } else {
                let otherIndex = groupIndex == 0 ? 1 : 0
                let other = groups[otherIndex]
                let isOtherFirst = otherIndex < groupIndex
                Button(
                    moveTitle(isOtherFirst: isOtherFirst, isSideBySide: isSideBySide),
                    systemImage: moveSystemImage(isOtherFirst: isOtherFirst, isSideBySide: isSideBySide)
                ) {
                    model.moveTab(item, toGroup: other.id, atIndexAmongOthers: other.items.count)
                }
            }
        }
    }

    private func moveTitle(isOtherFirst: Bool, isSideBySide: Bool) -> LocalizedStringKey {
        switch (isSideBySide, isOtherFirst) {
        case (false, true): "Move to Group Above"
        case (false, false): "Move to Group Below"
        case (true, true): "Move to Group on the Left"
        case (true, false): "Move to Group on the Right"
        }
    }

    private func moveSystemImage(isOtherFirst: Bool, isSideBySide: Bool) -> String {
        switch (isSideBySide, isOtherFirst) {
        case (false, true): "arrow.up"
        case (false, false): "arrow.down"
        case (true, true): "arrow.left"
        case (true, false): "arrow.right"
        }
    }
}
