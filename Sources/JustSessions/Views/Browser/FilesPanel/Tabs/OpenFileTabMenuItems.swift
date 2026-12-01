import SwiftUI

struct OpenFileTabMenuItems: View {
    let file: ProjectFileReference
    let group: FilesPanelTabGroup
    let model: ProjectFilesPanelModel
    let onShowInFileList: () -> Void
    let onError: @MainActor (String) -> Void

    var body: some View {
        if group.isPreview(file) {
            Button("Keep Open", systemImage: "pin") { model.tabGroups.keepOpen(file) }
        }
        Button("Close Tab", systemImage: "xmark") { model.closeFile(file) }
        Button("Close Other Tabs") { model.closeFiles(otherThan: file) }
            .disabled(group.files.count < 2)
        Button("Close Tabs to the Right") { model.closeFiles(after: file) }
            .disabled(group.filesAfter(file).isEmpty)
        Button("Close All Tabs") { model.closeFiles(inGroupOf: file) }
        Divider()
        FilesPanelTabGroupMenuItems(item: .file(file), model: model)
        Button("Show in File List", systemImage: "list.bullet.indent", action: onShowInFileList)
        Divider()
        ProjectFileMenuItems(item: file, isFolder: false, onError: onError)
    }
}
