import SwiftUI

struct FilesPanelTabRow: View {
    let model: ProjectFilesPanelModel
    let group: FilesPanelTabGroup
    let drag: FilesPanelTabDrag
    var minimumEmptyWidth: CGFloat = 0
    let onShowInFileList: (ProjectFileReference) -> Void
    let onError: @MainActor (String) -> Void

    var body: some View {
        HStack(spacing: 0) {
            FilesPanelTabStrip(model: model, group: group, drag: drag, onShowInFileList: onShowInFileList, onError: onError)
                .layoutPriority(1)
            Spacer(minLength: minimumEmptyWidth)
        }
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .global)
        } action: { frame in
            drag.frames.strips[group.id] = frame
        }
    }
}
