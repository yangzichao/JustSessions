import JustSessionsPhoneProtocol

struct MacTabList: Equatable {
    let waitingSessions: [PhoneSessionSummary]
    let windows: [PhoneTabWindow]
    let sessionsOutsideTabs: [PhoneSessionSummary]
    let mirrorsMacTabs: Bool
    let switchingOrder: [String]

    init(sessions: [PhoneSessionSummary], layout: PhoneTabLayout?) {
        waitingSessions = sessions.filter { $0.status == .waiting }
        guard let layout else {
            windows = []
            sessionsOutsideTabs = sessions.filter { $0.status != .waiting }
            mirrorsMacTabs = false
            switchingOrder = (waitingSessions + sessionsOutsideTabs).map(\.id)
            return
        }
        let listedSessionIDs = Set(sessions.map(\.id))
        let tabSessionIDs = layout.windows.flatMap { $0.groups.flatMap(\.tabs) }.compactMap(\.sessionID)
            .filter(listedSessionIDs.contains)
        let sessionIDsInTabs = Set(tabSessionIDs)
        windows = layout.windows
        sessionsOutsideTabs = sessions.filter { !sessionIDsInTabs.contains($0.id) }
        mirrorsMacTabs = true
        var seenSessionIDs: Set<String> = []
        switchingOrder = (tabSessionIDs + sessionsOutsideTabs.map(\.id)).filter { seenSessionIDs.insert($0).inserted }
    }

    var showsWindowTitles: Bool { windows.count > 1 }

    func sessionID(after sessionID: String) -> String? {
        neighbor(of: sessionID, offset: 1)
    }

    func sessionID(before sessionID: String) -> String? {
        neighbor(of: sessionID, offset: -1)
    }

    func position(of sessionID: String) -> Int? {
        switchingOrder.firstIndex(of: sessionID).map { $0 + 1 }
    }

    func tab(showing sessionID: String) -> (tab: PhoneTab, group: PhoneTabGroup, window: PhoneTabWindow)? {
        for window in windows {
            for group in window.groups {
                if let tab = group.tabs.first(where: { $0.sessionID == sessionID }) { return (tab, group, window) }
            }
        }
        return nil
    }

    private func neighbor(of sessionID: String, offset: Int) -> String? {
        guard let index = switchingOrder.firstIndex(of: sessionID) else { return nil }
        let neighborIndex = index + offset
        return switchingOrder.indices.contains(neighborIndex) ? switchingOrder[neighborIndex] : nil
    }
}
