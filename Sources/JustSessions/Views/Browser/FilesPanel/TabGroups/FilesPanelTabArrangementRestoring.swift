import SwiftUI

struct FilesPanelTabArrangementRestoring: ViewModifier {
    let panels: ProjectFilesPanels

    @SceneStorage("filesPanelTabArrangement") private var savedArrangement = FilesPanelTabArrangement.standard

    func body(content: Content) -> some View {
        content
            .onAppear { panels.shown.tabGroups.restoreOnce(savedArrangement) }
            .onChange(of: panels.shown.tabGroups.arrangement) { _, arrangement in
                savedArrangement = arrangement
            }
    }
}
