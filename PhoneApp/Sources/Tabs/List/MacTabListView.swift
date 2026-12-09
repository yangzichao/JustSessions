import JustSessionsAppearance
import JustSessionsPhoneProtocol
import SwiftUI

struct MacTabListView: View {
    let connection: MacConnectionModel
    @Binding var selectedSessionID: String?
    @State private var collapsedGroupKeys: Set<String> = []
    @State private var explainedTab: ExplainedMacTab?

    var body: some View {
        let state = connection.sessionState
        let tabList = state.tabList
        let listedSessionIDs = Set(state.sessions.map(\.id))
        List(selection: $selectedSessionID) {
            if connection.connectionState == .unreachable {
                Section {
                    UnreachableCard(macName: connection.pairedMac.macName, onRetry: connection.reconnectNow)
                        .listRowBackground(ThemePalette.raisedSurface.color)
                }
            }
            if !tabList.waitingSessions.isEmpty {
                Section {
                    ForEach(tabList.waitingSessions) { session in
                        sessionRow(session)
                    }
                } header: {
                    MacTabListSectionTitle(text: "Waiting for you")
                }
            }
            ForEach(Array(tabList.windows.enumerated()), id: \.offset) { windowIndex, window in
                ForEach(window.groups) { group in
                    let collapseKey = "\(windowIndex)/\(group.id)"
                    let isCollapsed = collapsedGroupKeys.contains(collapseKey)
                    Section {
                        if !isCollapsed {
                            ForEach(group.tabs) { tab in
                                tabRow(
                                    tab, availability: MacTabAvailability(tab: tab, group: group, listedSessionIDs: listedSessionIDs),
                                    group: group, isShownOnMac: window.selectedTabID == tab.id)
                            }
                        }
                    } header: {
                        VStack(alignment: .leading, spacing: 6) {
                            if tabList.showsWindowTitles, group.id == window.groups.first?.id {
                                MacTabListSectionTitle(text: "Window \(windowIndex + 1)")
                            }
                            MacTabGroupHeading(group: group, isCollapsed: isCollapsed) {
                                withAnimation(.snappy) { toggleCollapsed(collapseKey) }
                            }
                        }
                    }
                }
            }
            if !tabList.sessionsOutsideTabs.isEmpty {
                Section {
                    ForEach(tabList.sessionsOutsideTabs) { session in
                        sessionRow(session)
                    }
                } header: {
                    MacTabListSectionTitle(text: tabList.mirrorsMacTabs ? "Not in a tab" : "Running")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(ThemePalette.sidebarSurface)
        .opacity(connection.connectionState.isConnected || state.sessions.isEmpty ? 1 : 0.92)
        .animation(.default, value: tabList)
        .alert(
            explainedTab?.title ?? "", isPresented: explanationIsPresented, presenting: explainedTab,
            actions: { _ in Button("OK", role: .cancel) {} },
            message: { explained in explained.availability.explanation }
        )
    }

    private func sessionRow(_ session: PhoneSessionSummary) -> some View {
        NavigationLink(value: session.id) { SessionRowView(session: session) }
            .listRowBackground(rowBackground(isSelected: selectedSessionID == session.id, toolName: session.toolName, ring: nil))
    }

    @ViewBuilder
    private func tabRow(_ tab: PhoneTab, availability: MacTabAvailability, group: PhoneTabGroup, isShownOnMac: Bool) -> some View {
        let ring = isShownOnMac ? ThemeColor(role: .tabGroup(group.colorIndex)) : nil
        let isSelected = availability.sessionID != nil && selectedSessionID == availability.sessionID
        Group {
            if let sessionID = availability.sessionID {
                NavigationLink(value: sessionID) { MacTabRow(tab: tab, availability: availability) }
            } else {
                Button {
                    explainedTab = ExplainedMacTab(title: tab.title, availability: availability)
                } label: {
                    MacTabRow(tab: tab, availability: availability)
                }
                .buttonStyle(.plain)
            }
        }
        .listRowBackground(rowBackground(isSelected: isSelected, toolName: tab.toolName, ring: ring))
        .accessibilityHint(isShownOnMac ? Text("Shown on the Mac") : Text(verbatim: ""))
    }

    private func rowBackground(isSelected: Bool, toolName: String?, ring: ThemeColor?) -> some View {
        ZStack {
            Rectangle()
                .fill(
                    isSelected
                        ? ThemeColor(role: .selectedRow(toolName.flatMap(ProviderBrand.init(rawValue:)))).color
                        : ThemePalette.raisedSurface.color)
            if let ring {
                RoundedRectangle(.card)
                    .strokeBorder(ring, lineWidth: 2)
                    .padding(3)
            }
        }
    }

    private var explanationIsPresented: Binding<Bool> {
        Binding(get: { explainedTab != nil }, set: { if !$0 { explainedTab = nil } })
    }

    private func toggleCollapsed(_ collapseKey: String) {
        if collapsedGroupKeys.contains(collapseKey) {
            collapsedGroupKeys.remove(collapseKey)
        } else {
            collapsedGroupKeys.insert(collapseKey)
        }
    }
}

struct ExplainedMacTab: Equatable {
    let title: String
    let availability: MacTabAvailability
}

struct MacTabListSectionTitle: View {
    let text: LocalizedStringKey

    var body: some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(ThemePalette.secondaryText)
            .textCase(nil)
    }
}
