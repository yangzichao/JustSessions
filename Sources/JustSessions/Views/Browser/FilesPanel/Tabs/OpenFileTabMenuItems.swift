import SwiftUI

struct OpenFileTabMenuItems: View {
    let tab: OpenProjectFileTab
    let model: ProjectFilesPanelModel
    let onShowInFileList: () -> Void
    let onError: @MainActor (String) -> Void

    private var isLastTab: Bool { model.openFiles.tabs.last?.file == tab.file }

    var body: some View {
        if tab.isPreview {
            Button("Keep Open", systemImage: "pin") { model.openFiles.keepOpen(tab.file) }
        }
        Button("Close Tab", systemImage: "xmark") { model.closeFile(tab.file) }
        Button("Close Other Tabs") { model.closeFiles(otherThan: tab.file) }
            .disabled(model.openFiles.tabs.count < 2)
        Button("Close Tabs to the Right") { model.closeFiles(after: tab.file) }
            .disabled(isLastTab)
        Button("Close All Tabs") { model.closeAllFiles() }
        Divider()
        Button("Show in File List", systemImage: "list.bullet.indent", action: onShowInFileList)
        Divider()
        ProjectFileMenuItems(item: tab.file, isFolder: false, onError: onError)
    }
}
