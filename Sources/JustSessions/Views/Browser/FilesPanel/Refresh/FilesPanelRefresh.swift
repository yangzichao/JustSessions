import SwiftUI

@MainActor
struct FilesPanelRefresh {
    let readsFiles: Bool
    let readsChanges: Bool

    init(tabGroups: FilesPanelTabGroups) {
        readsChanges = tabGroups.isShown(.changes)
        readsFiles = tabGroups.groups.contains { $0.selectedItem != .changes }
    }

    func read(_ model: ProjectFilesPanelModel) {
        if readsFiles { model.browser.refresh() }
        if readsChanges { model.changes.refresh() }
        model.reloadShownFiles()
    }

    var label: LocalizedStringKey {
        switch (readsFiles, readsChanges) {
        case (true, true): "Refresh files and changes"
        case (false, true): "Refresh changes"
        default: "Refresh files"
        }
    }
}
