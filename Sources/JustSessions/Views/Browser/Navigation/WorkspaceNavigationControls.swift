import SwiftUI

struct WorkspaceNavigationControls: ViewModifier {
    let store: ConversationStore
    @Binding var history: WorkspaceNavigationHistory
    @Binding var sessionSelection: SessionMultiSelection
    @Binding var isSidebarHidden: Bool
    @Binding var isFilesPanelShown: Bool
    let listedConversationIDs: Set<String>
    let isEnabled: Bool
    let onNewSession: (ProjectLocation) -> Void

    private var shownLocation: WorkspaceLocation? {
        WorkspaceLocation.shown(
            selectedTabID: store.selectedTerminalID,
            onlySelectedConversationID: sessionSelection.onlySelectedConversationID
        )
    }

    func body(content: Content) -> some View {
        let navigation = navigation
        content
            .titleBarControls(isSidebarHidden: $isSidebarHidden, isFilesPanelShown: $isFilesPanelShown, navigation: navigation)
            .focusedSceneValue(\.workspaceNavigation, navigation)
            .onChange(of: shownLocation, initial: true) { previous, location in
                recordShownLocation(location, after: previous)
            }
    }

    private var navigation: WorkspaceNavigation {
        guard isEnabled else { return WorkspaceNavigation() }
        return WorkspaceNavigation(
            history: history,
            shown: shownLocation,
            store: store,
            listedConversationIDs: listedConversationIDs,
            go: show,
            openJumpPalette: openJumpPalette
        )
    }

    private func openJumpPalette() {
        guard let window = store.windowRegistry.window(of: store), window.attachedSheet == nil else { return }
        JumpPalettePresenter.shared.show(store.jumpPaletteItems(), over: window, onChoose: show)
    }

    private func show(_ choice: JumpPaletteChoice) {
        switch choice.target {
        case .tab(let tabID):
            store.showTabOfAnyWindow(tabID)
        case .conversation(let conversationID):
            guard let conversation = store.conversation(withID: conversationID) else { return }
            if choice.resumesSession {
                store.resume(conversation)
            } else if store.showRunningCLI(for: conversation) {
                sessionSelection.clear()
            } else {
                show(.conversation(conversationID))
            }
        case .project(let projectPath):
            onNewSession(ProjectLocation(key: projectPath))
        }
    }

    private func recordShownLocation(_ location: WorkspaceLocation?, after previous: WorkspaceLocation?) {
        guard let location else { return }
        if store.areTabsOfOneSplit(previous, location) {
            history.replaceCurrent(with: location)
        } else {
            history.record(location)
        }
    }

    private func show(_ destination: WorkspaceNavigation.Destination) {
        history.moveBeforeShowing(entryAt: destination.entryIndex)
        show(destination.location)
    }

    private func show(_ location: WorkspaceLocation) {
        switch location {
        case .tab(let tabID):
            store.selectTerminal(tabID)
        case .conversation(let conversationID):
            sessionSelection.selectOnly(conversationID)
            store.selectTerminal(nil)
        }
    }
}
