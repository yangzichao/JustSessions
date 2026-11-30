import SwiftUI

struct FilesPanel: View {
    let store: ConversationStore
    let model: ProjectFilesPanelModel
    @Binding var searchText: String

    var body: some View {
        VStack(spacing: 0) {
            FilesPanelHeader(store: store, browser: model.browser)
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
        .background(ThemePalette.sidebarSurface)
        .ignoresSafeArea(edges: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel")
    }
}
