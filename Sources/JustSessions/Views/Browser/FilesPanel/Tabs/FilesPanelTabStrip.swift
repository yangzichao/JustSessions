import SwiftUI

struct FilesPanelTabStrip: View {
    static var chipHeight: CGFloat { InterfaceScale.points(24) }

    let model: ProjectFilesPanelModel
    let group: FilesPanelTabGroup
    let drag: FilesPanelTabDrag
    let onShowInFileList: (ProjectFileReference) -> Void
    let onError: @MainActor (String) -> Void

    @State private var tabsWidth = CGFloat.infinity

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(group.items, id: \.self) { item in
                        chip(for: item).id(item)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { tabsWidth = $0 }
            }
            .onAppear { scrollProxy.scrollTo(group.selectedItem) }
            .onChange(of: group.selectedItem) { _, selectedItem in
                withAnimation(ThemeMotion.disclosure) { scrollProxy.scrollTo(selectedItem) }
            }
        }
        .frame(maxWidth: tabsWidth)
    }

    static func changesTabCount(of changes: ProjectChanges?) -> Int? {
        guard let changedFiles = changes?.changes, !changedFiles.isEmpty else { return nil }
        return changedFiles.count
    }

    @ViewBuilder
    private func chip(for item: FilesPanelTabItem) -> some View {
        switch item {
        case .files:
            FilesPanelTabChip(title: "Files", systemImage: "folder", isSelected: group.selectedItem == item) {
                model.selectTab(item)
            }
            .contextMenu { FilesPanelTabGroupMenuItems(item: item, model: model) }
            .accessibilityIdentifier("filesPanel.tab.files")
            .filesPanelTabDragging(.init(item: item, title: Text("Files"), systemImage: "folder"), drag: drag, model: model)
        case .changes:
            FilesPanelTabChip(
                title: "Changes", systemImage: "plusminus", count: Self.changesTabCount(of: model.changes.changes),
                isSelected: group.selectedItem == item
            ) {
                model.selectTab(item)
            }
            .contextMenu { FilesPanelTabGroupMenuItems(item: item, model: model) }
            .accessibilityIdentifier("filesPanel.tab.changes")
            .onboardingTourStop(.filesPanelTabs)
            .filesPanelTabDragging(.init(item: item, title: Text("Changes"), systemImage: "plusminus"), drag: drag, model: model)
        case .file(let file):
            OpenFileTabChip(
                file: file,
                isPreview: group.isPreview(file),
                isSelected: group.selectedItem == item,
                onSelect: { model.selectTab(item) },
                onKeepOpen: { model.tabGroups.keepOpen(file) },
                onClose: { model.closeFile(file) }
            ) {
                OpenFileTabMenuItems(
                    file: file, group: group, model: model, onShowInFileList: { onShowInFileList(file) }, onError: onError)
            }
            .filesPanelTabDragging(
                .init(item: item, title: Text(verbatim: file.name), systemImage: ProjectFileIcon.systemImage(forFileNamed: file.name)),
                drag: drag, model: model)
        }
    }
}
