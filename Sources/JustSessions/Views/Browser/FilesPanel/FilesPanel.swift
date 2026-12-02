import SwiftUI

struct FilesPanel: View {
    let store: ConversationStore
    let model: ProjectFilesPanelModel
    @Binding var tabArrangement: FilesPanelTabArrangement
    @Binding var searchText: String
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
            if model.browser.project != nil {
                FilesPanelTabGroupsView(store: store, model: model, searchText: $searchText, onShowInFileList: showInFileList)
            } else {
                FilesPanelFileList(
                    store: store, browser: model.browser, shownFile: nil, searchText: $searchText, onOpenFile: { _ in },
                    onKeepFileOpen: { _ in })
            }
        }
        .background(ThemePalette.sidebarSurface)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel")
        .onChange(of: model.tabGroups.arrangement) { _, arrangement in
            tabArrangement = arrangement
        }
    }

    private var header: some View {
        let refresh = FilesPanelRefresh(tabGroups: model.tabGroups)
        return FilesPanelHeader(
            store: store, browser: model.browser, refreshLabel: refresh.label,
            onRefresh: {
                if refresh.readsFiles { model.browser.refresh() }
                if refresh.readsChanges { model.changes.refresh() }
            }
        ) {
            FilesPanelPositionButton()
            FilesPanelExpandButton(isExpanded: $isExpanded)
        }
        .filesPanelDocking()
    }

    private func showInFileList(_ file: ProjectFileReference) {
        searchText = ""
        model.browser.reveal(file.path)
        model.selectTab(.files)
    }
}
