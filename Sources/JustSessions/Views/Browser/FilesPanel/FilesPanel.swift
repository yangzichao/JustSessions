import SwiftUI

struct FilesPanel: View {
    let store: ConversationStore
    let model: ProjectFilesPanelModel
    @Binding var tabArrangement: FilesPanelTabArrangement
    @Binding var searchText: String
    @Binding var isExpanded: Bool

    @State private var drag: FilesPanelTabDrag

    init(
        store: ConversationStore, model: ProjectFilesPanelModel, tabArrangement: Binding<FilesPanelTabArrangement>,
        searchText: Binding<String>, isExpanded: Binding<Bool>, drag: FilesPanelTabDrag = FilesPanelTabDrag()
    ) {
        self.store = store
        self.model = model
        _tabArrangement = tabArrangement
        _searchText = searchText
        _isExpanded = isExpanded
        _drag = State(initialValue: drag)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if model.browser.project != nil {
                FilesPanelTabGroupsView(
                    store: store, model: model, drag: drag, searchText: $searchText, onShowInFileList: showInFileList)
            } else {
                FilesPanelFileList(
                    store: store, browser: model.browser, shownFile: nil, searchText: $searchText, onOpenFile: { _ in },
                    onKeepFileOpen: { _ in })
            }
        }
        .background(ThemePalette.sidebarSurface)
        .overlay { FilesPanelTabDropHighlight(drag: drag, groups: model.tabGroups.groups) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel")
        .onChange(of: model.tabGroups.arrangement) { _, arrangement in
            tabArrangement = arrangement
        }
    }

    private var header: some View {
        let refresh = FilesPanelRefresh(tabGroups: model.tabGroups)
        return FilesPanelHeader(
            browser: model.browser, refreshLabel: refresh.label,
            onRefresh: {
                if refresh.readsFiles { model.browser.refresh() }
                if refresh.readsChanges { model.changes.refresh() }
            }
        ) {
            if let firstGroup = model.tabGroups.groups.first {
                FilesPanelTabRow(
                    model: model, group: firstGroup, drag: drag, minimumEmptyWidth: Self.headerDragSpaceWidth,
                    onShowInFileList: showInFileList, onError: store.showError
                )
                .id(firstGroup.id)
            }
        } accessory: {
            FilesPanelPositionButton()
            FilesPanelExpandButton(isExpanded: $isExpanded)
        }
    }

    private static var headerDragSpaceWidth: CGFloat { InterfaceScale.points(24) }

    private func showInFileList(_ file: ProjectFileReference) {
        searchText = ""
        model.browser.reveal(file.path)
        model.selectTab(.files)
    }
}
