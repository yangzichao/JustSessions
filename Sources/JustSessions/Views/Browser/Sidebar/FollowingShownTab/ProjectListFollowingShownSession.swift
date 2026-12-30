import SwiftUI

struct ProjectListFollowingShownSession: ViewModifier {
    let shownSessionID: String?
    let listRow: (String) -> Void
    let listedRowID: (String) -> SidebarRowID?

    @State private var sessionIDToScrollTo: String?

    func body(content: Content) -> some View {
        let rowIDToScrollTo = rowIDToScrollTo
        ScrollViewReader { scrollProxy in
            content
                .onChange(of: shownSessionID) { _, shownSessionID in
                    sessionIDToScrollTo = shownSessionID
                    if let shownSessionID { listRow(shownSessionID) }
                }
                .task(id: rowIDToScrollTo) {
                    guard let rowIDToScrollTo else { return }
                    withAnimation { scrollProxy.scrollTo(rowIDToScrollTo) }
                    sessionIDToScrollTo = nil
                }
        }
    }

    private var rowIDToScrollTo: SidebarRowID? {
        guard let sessionIDToScrollTo, sessionIDToScrollTo == shownSessionID else { return nil }
        return listedRowID(sessionIDToScrollTo)
    }
}
