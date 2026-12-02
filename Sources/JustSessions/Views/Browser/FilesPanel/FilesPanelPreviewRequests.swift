import SwiftUI

struct FilesPanelPreviewRequests: ViewModifier {
    let store: ConversationStore
    let panel: ProjectFilesPanelModel
    @Binding var isPanelShown: Bool

    func body(content: Content) -> some View {
        content.onChange(of: store.filesPanelPreviewRequest) { _, request in
            guard let request else { return }
            isPanelShown = true
            panel.show(request, hostIsDisconnected: store.isDisconnected(request.project.host))
        }
    }
}
