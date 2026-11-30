import SwiftUI

struct SidebarSettingsView: View {
    let store: ConversationStore
    @AppStorage(SidebarSubagentRows.showsSubagentsUserDefaultsKey) private var showsSubagents = false

    var body: some View {
        SettingsPageLayout(title: "Sidebar") {
            SettingsGroup {
                SettingsSwitchRow(
                    "Show subagents under the sessions that started them",
                    help: SettingsRowHelp(
                        title: "Subagents",
                        explanation:
                            "A session whose subagents ran sessions of their own gets a chevron before its icon. Click it to list them under the session and read them. Kiro's aren't listed; on SSH hosts, only Codex's and Antigravity's are.",
                        accessibilityIdentifier: "settings.help.subagents"
                    ),
                    accessibilityIdentifier: "settings.showsSubagents",
                    isOn: $showsSubagents
                )
            }
            ShownSessionProvidersSection(store: store)
        }
    }
}
