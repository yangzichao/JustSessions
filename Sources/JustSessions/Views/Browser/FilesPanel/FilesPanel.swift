import SwiftUI

struct FilesPanel: View {
    let store: ConversationStore
    let model: ProjectFilesPanelModel
    @Binding var tab: FilesPanelTab
    @Binding var searchText: String
    @Binding var isExpanded: Bool
    let isSidebarHidden: Bool

    private var shownTab: FilesPanelTab {
        tab == .openFile && model.openFiles.isEmpty ? .files : tab
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if model.browser.project != nil {
                FilesPanelTabStrip(
                    model: model, shownTab: shownTab, onSelectTab: { tab = $0 }, onShowInFileList: showInFileList,
                    onError: store.showError)
                ThemeDivider()
            }
            switch shownTab {
            case .files:
                FilesPanelFileList(
                    store: store, browser: model.browser, shownFile: model.openFiles.selectedFile, searchText: $searchText,
                    onOpenFile: { openFile($0, keepsOpen: false) }, onKeepFileOpen: { openFile($0, keepsOpen: true) })
            case .changes:
                ProjectChangesView(store: store, changesModel: model.changes)
            case .openFile:
                FilesPanelFileReader(
                    store: store, model: model, searchText: $searchText, onOpenFile: { openFile($0, keepsOpen: false) },
                    onKeepFileOpen: { openFile($0, keepsOpen: true) })
            }
        }
        .background(ThemePalette.sidebarSurface)
        .ignoresSafeArea(edges: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel")
    }

    @ViewBuilder
    private var header: some View {
        let expandButton = FilesPanelExpandButton(isExpanded: $isExpanded)
        switch shownTab {
        case .files, .openFile:
            FilesPanelHeader(store: store, browser: model.browser, isSidebarHidden: isSidebarHidden && isExpanded) {
                expandButton
            }
        case .changes:
            FilesPanelHeader(
                store: store, browser: model.browser, isSidebarHidden: isSidebarHidden && isExpanded,
                refreshLabel: "Refresh changes", onRefresh: model.changes.refresh
            ) {
                expandButton
            }
        }
    }

    private func openFile(_ file: ProjectFileReference, keepsOpen: Bool) {
        model.openFile(file, keepsOpen: keepsOpen)
        tab = .openFile
    }

    private func showInFileList(_ file: ProjectFileReference) {
        searchText = ""
        model.browser.reveal(file.path)
        tab = .files
    }
}
