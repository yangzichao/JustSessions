import SwiftUI

struct SidebarListFollowingShownTab<RowID: Hashable>: ViewModifier {
    let store: ConversationStore
    let listRow: (TerminalSession) -> Void
    let listedRowID: (TerminalSession) -> RowID?

    @State private var tabIDToScrollTo: UUID?

    func body(content: Content) -> some View {
        let rowIDToScrollTo = rowIDToScrollTo
        ScrollViewReader { scrollProxy in
            content
                .onChange(of: store.selectedTerminalID, initial: true) { _, shownTabID in
                    tabIDToScrollTo = shownTabID
                    if let shownTab = store.selectedTerminal { listRow(shownTab) }
                }
                .task(id: rowIDToScrollTo) {
                    guard let rowIDToScrollTo else { return }
                    withAnimation { scrollProxy.scrollTo(rowIDToScrollTo) }
                    tabIDToScrollTo = nil
                }
        }
    }

    private var rowIDToScrollTo: RowID? {
        guard let tabIDToScrollTo, let shownTab = store.selectedTerminal, shownTab.id == tabIDToScrollTo else { return nil }
        return listedRowID(shownTab)
    }
}
