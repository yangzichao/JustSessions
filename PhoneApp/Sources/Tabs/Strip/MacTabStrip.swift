import JustSessionsPhoneProtocol
import SwiftUI

struct MacTabStrip: View {
    static let height: CGFloat = 40

    let window: PhoneTabWindow
    let openSessionID: String
    let listedSessionIDs: Set<String>
    let onSwitch: (String) -> Void
    let onExplain: (ExplainedMacTab) -> Void
    @State private var collapsedGroupIDs: Set<String> = []

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(window.groups) { group in
                        groupSection(group)
                    }
                }
                .padding(.horizontal, 12)
            }
            .onAppear { scrollProxy.scrollTo(openSessionID) }
            .onChange(of: openSessionID) { _, sessionID in
                withAnimation(.snappy) { scrollProxy.scrollTo(sessionID) }
            }
        }
        .frame(height: Self.height)
        .background(ThemePalette.sidebarSurface)
        .overlay(alignment: .bottom) { Rectangle().fill(ThemePalette.hairline).frame(height: 1) }
        .accessibilityIdentifier("session.tabStrip")
    }

    private func groupSection(_ group: PhoneTabGroup) -> some View {
        let color = ThemeColor(role: .tabGroup(group.colorIndex))
        let isCollapsed = collapsedGroupIDs.contains(group.id)
        return HStack(alignment: .bottom, spacing: 2) {
            MacTabStripGroupLabel(group: group, color: color, isCollapsed: isCollapsed) {
                withAnimation(.snappy) { toggleCollapsed(group.id) }
            }
            if !isCollapsed {
                ForEach(group.tabs) { tab in
                    let availability = MacTabAvailability(tab: tab, group: group, listedSessionIDs: listedSessionIDs)
                    MacTabStripTab(
                        tab: tab, availability: availability, color: color,
                        isOpen: availability.sessionID != nil && availability.sessionID == openSessionID
                    ) {
                        if let sessionID = availability.sessionID {
                            onSwitch(sessionID)
                        } else {
                            onExplain(ExplainedMacTab(title: tab.title, availability: availability))
                        }
                    }
                    .id(availability.sessionID ?? tab.id)
                }
            }
        }
        .overlay(alignment: .bottom) { Rectangle().fill(color).frame(height: 2) }
    }

    private func toggleCollapsed(_ groupID: String) {
        if collapsedGroupIDs.contains(groupID) {
            collapsedGroupIDs.remove(groupID)
        } else {
            collapsedGroupIDs.insert(groupID)
        }
    }
}
