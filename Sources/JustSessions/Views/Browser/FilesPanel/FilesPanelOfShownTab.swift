import SwiftUI

struct FilesPanelOfShownTab: View {
    let store: ConversationStore
    let panels: ProjectFilesPanels
    @Binding var searchText: String
    @Binding var isExpanded: Bool

    var body: some View {
        FilesPanel(store: store, model: panels.shown, searchText: $searchText, isExpanded: $isExpanded)
    }
}
