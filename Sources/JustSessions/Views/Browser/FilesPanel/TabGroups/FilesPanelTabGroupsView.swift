import SwiftUI

struct FilesPanelTabGroupsView: View {
    let store: ConversationStore
    let model: ProjectFilesPanelModel
    @Binding var searchText: String
    let onShowInFileList: (ProjectFileReference) -> Void

    @State private var drag: FilesPanelTabDrag

    init(
        store: ConversationStore, model: ProjectFilesPanelModel, searchText: Binding<String>,
        onShowInFileList: @escaping (ProjectFileReference) -> Void, drag: FilesPanelTabDrag = FilesPanelTabDrag()
    ) {
        self.store = store
        self.model = model
        _searchText = searchText
        self.onShowInFileList = onShowInFileList
        _drag = State(initialValue: drag)
    }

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
        .overlay { FilesPanelTabDropHighlight(drag: drag, groups: groups) }
    }

    private func groupView(_ group: FilesPanelTabGroup, among groups: [FilesPanelTabGroup]) -> some View {
        FilesPanelTabGroupView(
            store: store, model: model, group: group, drag: drag,
            isFileListShownElsewhere: groups.contains { $0.id != group.id && $0.selectedItem == .files },
            searchText: $searchText, onShowInFileList: onShowInFileList
        )
        .id(group.id)
    }
}
