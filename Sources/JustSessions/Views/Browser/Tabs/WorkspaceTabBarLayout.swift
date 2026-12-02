import SwiftUI

struct WorkspaceTabBarLayout<Content: View>: View {
    let store: ConversationStore
    let isSidebarHidden: Bool
    let onRenameConversation: (Conversation) -> Void
    let onNewSession: () -> Void
    let onCloseTerminal: (UUID) -> Void
    let onDeleteConversation: (Conversation) -> Void
    let onCloseTabGroup: ([UUID], _ projectName: String) -> Void
    let content: Content

    @Environment(\.titleBarRow) private var titleBarRow
    @StateObject private var hoverCards = TabHoverCardController()

    init(
        store: ConversationStore,
        isSidebarHidden: Bool,
        onRenameConversation: @escaping (Conversation) -> Void,
        onNewSession: @escaping () -> Void,
        onCloseTerminal: @escaping (UUID) -> Void,
        onDeleteConversation: @escaping (Conversation) -> Void,
        onCloseTabGroup: @escaping ([UUID], _ projectName: String) -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.store = store
        self.isSidebarHidden = isSidebarHidden
        self.onRenameConversation = onRenameConversation
        self.onNewSession = onNewSession
        self.onCloseTerminal = onCloseTerminal
        self.onDeleteConversation = onDeleteConversation
        self.onCloseTabGroup = onCloseTabGroup
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            if store.terminalSessions.isEmpty {
                Color.clear.frame(height: titleBarRow.height)
            } else {
                WorkspaceTabBar(
                    store: store,
                    leadingClearance: isSidebarHidden ? titleBarRow.controlsTrailingEdge : 0,
                    trailingClearance: titleBarRow.trailingControlsWidth,
                    onRenameConversation: onRenameConversation,
                    onNewSession: onNewSession,
                    onCloseTerminal: onCloseTerminal,
                    onDeleteConversation: onDeleteConversation,
                    onCloseTabGroup: onCloseTabGroup
                )
                // Above the area below it, which sits in the title bar's safe area too, since the bar is shorter than
                // the title bar. A background there extends up through that safe area, as the preview's and a tab's
                // ended bar do, and it covered the bar whenever one of them showed.
                .zIndex(1)
            }
            content
        }
        .ignoresSafeArea(edges: .top)
        .environment(\.tabHoverCards, hoverCards)
        .overlay { TabHoverCardOverlay(store: store, controller: hoverCards) }
        .background(TabHoverCardEventWatcher(controller: hoverCards))
    }
}
