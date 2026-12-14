import SwiftUI

struct FilesPanelTabGroupView: View {
    let store: ConversationStore
    let model: ProjectFilesPanelModel
    let group: FilesPanelTabGroup
    let drag: FilesPanelTabDrag
    let showsTabRow: Bool
    let isFileListShownElsewhere: Bool
    @Binding var searchText: String
    let onShowInFileList: (ProjectFileReference) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if showsTabRow {
                FilesPanelTabRow(
                    model: model, group: group, drag: drag, onShowInFileList: onShowInFileList, onError: store.showError)
                ThemeDivider()
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    drag.frames.contents[group.id] = frame
                }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel.tabGroup")
    }

    @ViewBuilder
    private var content: some View {
        switch group.selectedItem {
        case .files:
            FilesPanelFileList(
                store: store, browser: model.browser, shownFile: model.fileGroupPreview.file,
                scrollPlaces: model.scrollPlaces, searchText: $searchText, onOpenFile: { model.openFile($0) },
                onKeepFileOpen: { model.openFile($0, keepsOpen: true) })
        case .changes:
            ProjectChangesView(store: store, changesModel: model.changes, scrollPlaces: model.scrollPlaces)
        case .file:
            FilesPanelFileReader(
                store: store, browser: model.browser, preview: model.preview(in: group.id),
                scrollPlaces: model.scrollPlaces, canShowFileList: !isFileListShownElsewhere, searchText: $searchText,
                onOpenFile: { model.openFile($0) }, onKeepFileOpen: { model.openFile($0, keepsOpen: true) })
        }
    }
}
