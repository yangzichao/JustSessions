import Foundation
import JustSessionsAppearance
import JustSessionsPhoneProtocol

enum PhoneTabLayoutCatalog {
    static func window(
        tabs: [PhoneTabSource],
        selectedTabID: UUID?,
        openableSessionIDs: Set<String>,
        projectDisplayName: (String) -> String
    ) -> PhoneTabWindow {
        let groups = TerminalTabGroup.groups(of: tabs, projectDirectoryKey: \.projectDirectoryKey)
        let colorIndices = TabGroupColorAssignment.colorIndices(
            forProjectKeys: groups.map(\.projectDirectoryKey), paletteSize: TabGroupHexColors.count)
        let phoneGroups = zip(groups, colorIndices).map { group, colorIndex in
            PhoneTabGroup(
                id: group.projectDirectoryKey,
                projectName: projectDisplayName(group.projectDirectoryKey),
                sshDestination: ProjectLocation(key: group.projectDirectoryKey).host.sshDestination,
                colorIndex: colorIndex,
                tabs: group.tabs.map { phoneTab(for: $0, openableSessionIDs: openableSessionIDs) }
            )
        }
        return PhoneTabWindow(groups: phoneGroups, selectedTabID: selectedTabID?.uuidString)
    }

    private static func phoneTab(for tab: PhoneTabSource, openableSessionIDs: Set<String>) -> PhoneTab {
        PhoneTab(
            id: tab.id.uuidString,
            title: tab.title,
            toolName: tab.provider?.rawValue,
            sessionID: tab.tmuxSessionName.flatMap { openableSessionIDs.contains($0) ? $0 : nil },
            status: PhoneTabStatus(tab.runStatus)
        )
    }
}

extension PhoneTabLayoutCatalog {
    @MainActor
    static func layout(in stores: [ConversationStore], openableSessionIDs: Set<String>) -> PhoneTabLayout {
        let windows = stores.filter { !$0.terminalSessions.isEmpty }.map { store in
            window(
                tabs: store.terminalSessions.map(PhoneTabSource.init),
                selectedTabID: store.selectedTerminalID,
                openableSessionIDs: openableSessionIDs,
                projectDisplayName: store.projectDisplayName(forProjectPath:)
            )
        }
        return PhoneTabLayout(windows: windows)
    }
}
