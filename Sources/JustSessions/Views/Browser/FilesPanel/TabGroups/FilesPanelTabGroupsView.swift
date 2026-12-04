import SwiftUI

struct FilesPanelTabGroupsView: View {
    let store: ConversationStore
    let model: ProjectFilesPanelModel
    let drag: FilesPanelTabDrag
    @Binding var searchText: String
    let onShowInFileList: (ProjectFileReference) -> Void

    var body: some View {
        let groups = model.tabGroups.groups
        FilesPanelSplit(showsSecond: groups.count > 1, configuration: .tabGroups) {
            if let first = groups.first {
                groupView(first, among: groups)
            }
        } second: {
            if groups.count > 1 {
                groupView(groups[1], among: groups)
            }
        }
    }

    private func groupView(_ group: FilesPanelTabGroup, among groups: [FilesPanelTabGroup]) -> some View {
        FilesPanelTabGroupView(
            store: store, model: model, group: group, drag: drag, showsTabRow: group.id != groups.first?.id,
            isFileListShownElsewhere: groups.contains { $0.id != group.id && $0.selectedItem == .files },
            searchText: $searchText, onShowInFileList: onShowInFileList
        )
        .id(group.id)
    }
}
