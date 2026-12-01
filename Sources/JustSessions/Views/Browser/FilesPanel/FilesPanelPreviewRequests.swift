import SwiftUI

struct FilesPanelPreviewRequests: ViewModifier {
    let store: ConversationStore
    let panel: ProjectFilesPanelModel
    @Binding var isPanelShown: Bool
    @Binding var tab: FilesPanelTab

    func body(content: Content) -> some View {
        content.onChange(of: store.filesPanelPreviewRequest) { _, request in
            guard let request else { return }
            isPanelShown = true
            tab = .openFile
            panel.show(request, hostIsDisconnected: store.isDisconnected(request.project.host))
        }
    }
}
