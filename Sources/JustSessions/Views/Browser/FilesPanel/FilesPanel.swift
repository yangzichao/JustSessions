import SwiftUI

struct FilesPanel: View {
    let store: ConversationStore
    let model: ProjectFilesPanelModel
    @Binding var searchText: String

    @SceneStorage("filesPanelTab") private var tab = FilesPanelTab.files

    var body: some View {
        VStack(spacing: 0) {
            header
            if model.browser.project != nil {
                FilesPanelTabPicker(selection: $tab, changeCount: model.changes.changes?.changes.count)
                    .padding(.horizontal, 8)
                    .padding(.top, 8)
                    .padding(.bottom, tab == .changes ? 4 : 0)
            }
            switch tab {
            case .files:
                files
            case .changes:
                ProjectChangesView(store: store, changesModel: model.changes)
            }
        }
        .background(ThemePalette.sidebarSurface)
        .ignoresSafeArea(edges: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel")
    }

    @ViewBuilder
    private var header: some View {
        switch tab {
        case .files:
            FilesPanelHeader(store: store, browser: model.browser)
        case .changes:
            FilesPanelHeader(store: store, browser: model.browser, refreshLabel: "Refresh changes", onRefresh: model.changes.refresh)
        }
    }

    @ViewBuilder
    private var files: some View {
        if model.browser.project != nil, !model.browser.isHostDisconnected {
            FilesPanelSearchField(text: $searchText)
        }
        FilesPanelSplit(showsPreview: model.preview.file != nil) {
            ProjectFileTreeView(
                store: store, browser: model.browser, shownFile: model.preview.file, searchText: searchText,
                onShowFile: model.showFile)
        } preview: {
            ProjectFilePreviewPane(store: store, preview: model.preview)
        }
    }
}
