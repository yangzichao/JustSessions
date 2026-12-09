import SwiftUI

struct SessionTabBar: View {
    let connection: MacConnectionModel
    let sessionID: String
    let onSwitch: (String) -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var explainedTab: ExplainedMacTab?

    var body: some View {
        let state = connection.sessionState
        let tabList = state.tabList
        Group {
            if horizontalSizeClass == .regular, let window = tabList.tab(showing: sessionID)?.window {
                MacTabStrip(
                    window: window, openSessionID: sessionID, listedSessionIDs: Set(state.sessions.map(\.id)), onSwitch: onSwitch,
                    onExplain: { explainedTab = $0 })
            } else {
                SessionTabHeader(
                    sessionID: sessionID, session: state.lastKnownSession(withID: sessionID),
                    hasEnded: state.hasEnded(sessionID: sessionID),
                    tabList: tabList, onSwitch: onSwitch)
            }
        }
        .alert(
            explainedTab?.title ?? "", isPresented: explanationIsPresented, presenting: explainedTab,
            actions: { _ in Button("OK", role: .cancel) {} },
            message: { explained in explained.availability.explanation }
        )
    }

    private var explanationIsPresented: Binding<Bool> {
        Binding(get: { explainedTab != nil }, set: { if !$0 { explainedTab = nil } })
    }
}
