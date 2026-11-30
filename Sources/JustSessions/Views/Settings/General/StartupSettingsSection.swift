import SwiftUI

struct StartupSettingsSection: View {
    let launchAtLoginSettingsStore: LaunchAtLoginSettingsStore
    @ObservedObject var tabReopeningSettingsStore: TabReopeningSettingsStore

    var body: some View {
        SettingsGroup("Startup") {
            LaunchAtLoginToggle(settingsStore: launchAtLoginSettingsStore)
            SettingsRowDivider()
            SettingsSwitchRow(
                "Reopen the tabs that were open when JustSessions quit",
                help: SettingsRowHelp(
                    title: "Reopening tabs",
                    explanation:
                        "A CLI or a plain terminal's shell still running in tmux reattaches. Other sessions resume when you select their tab, including after a Mac restart, and other plain terminals open a new shell in their folder. With this off, quitting ends plain terminals' shells.",
                    accessibilityIdentifier: "settings.help.reopeningTabs"
                ),
                accessibilityIdentifier: "settings.reopensTabsAtLaunch",
                isOn: Binding(
                    get: { tabReopeningSettingsStore.reopensTabsAtLaunch },
                    set: { tabReopeningSettingsStore.setReopensTabsAtLaunch($0) }
                )
            )
        }
    }
}
