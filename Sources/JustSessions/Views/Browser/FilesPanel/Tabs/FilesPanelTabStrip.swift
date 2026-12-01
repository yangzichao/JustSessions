import SwiftUI

struct FilesPanelTabStrip: View {
    static var chipHeight: CGFloat { InterfaceScale.points(24) }

    let model: ProjectFilesPanelModel
    let shownTab: FilesPanelTab
    let onSelectTab: (FilesPanelTab) -> Void
    let onShowInFileList: (ProjectFileReference) -> Void
    let onError: @MainActor (String) -> Void

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    FilesPanelTabChip(title: "Files", systemImage: "folder", isSelected: shownTab == .files) {
                        onSelectTab(.files)
                    }
                    .accessibilityIdentifier("filesPanel.tab.files")
                    FilesPanelTabChip(
                        title: "Changes", systemImage: "plusminus", count: model.changes.changes?.changes.count,
                        isSelected: shownTab == .changes
                    ) {
                        onSelectTab(.changes)
                    }
                    .accessibilityIdentifier("filesPanel.tab.changes")
                    ForEach(model.openFiles.tabs, id: \.file) { tab in
                        openFileChip(tab).id(tab.file)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
            .onChange(of: model.openFiles.selectedFile) { _, selectedFile in
                guard let selectedFile else { return }
                withAnimation(ThemeMotion.disclosure) { scrollProxy.scrollTo(selectedFile) }
            }
        }
        .background(ThemePalette.sidebarSurface)
    }

    private func openFileChip(_ tab: OpenProjectFileTab) -> some View {
        OpenFileTabChip(
            tab: tab,
            isSelected: shownTab == .openFile && model.openFiles.selectedFile == tab.file,
            onSelect: {
                model.selectFile(tab.file)
                onSelectTab(.openFile)
            },
            onKeepOpen: { model.openFiles.keepOpen(tab.file) },
            onClose: { model.closeFile(tab.file) }
        ) {
            OpenFileTabMenuItems(
                tab: tab, model: model, onShowInFileList: { onShowInFileList(tab.file) }, onError: onError)
        }
    }
}
