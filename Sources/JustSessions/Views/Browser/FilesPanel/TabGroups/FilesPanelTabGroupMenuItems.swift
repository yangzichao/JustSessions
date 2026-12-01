import SwiftUI

struct FilesPanelTabGroupMenuItems: View {
    let item: FilesPanelTabItem
    let model: ProjectFilesPanelModel

    var body: some View {
        let groups = model.tabGroups.groups
        if let groupIndex = groups.firstIndex(where: { $0.items.contains(item) }) {
            if model.tabGroups.canAddGroup {
                Button("Split Down", systemImage: "rectangle.split.1x2") { model.moveTabToNewGroup(item) }
                    .disabled(groups[groupIndex].items.count < 2)
            } else {
                let otherIndex = groupIndex == 0 ? 1 : 0
                let other = groups[otherIndex]
                Button(
                    otherIndex < groupIndex ? "Move to Group Above" : "Move to Group Below",
                    systemImage: otherIndex < groupIndex ? "arrow.up" : "arrow.down"
                ) {
                    model.moveTab(item, toGroup: other.id, atIndexAmongOthers: other.items.count)
                }
            }
        }
    }
}
