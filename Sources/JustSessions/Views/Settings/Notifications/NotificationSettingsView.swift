import SwiftUI

struct NotificationSettingsView: View {
    @ObservedObject var settingsStore: SessionNotificationSettingsStore
    @State private var isTurnedOffInSystemSettings = false

    var body: some View {
        SettingsPageLayout(title: "Notifications") {
            SettingsGroup(
                "Notify me when a session",
                help: SettingsRowHelp(
                    title: "Notifications",
                    explanation:
                        "Supports Claude Code, Codex, Antigravity, Pi, OpenCode, and Kiro CLI, on this Mac or an SSH host, including sessions running in tmux without an open tab. Sessions you are viewing do not notify you. Click a notification to open its session.",
                    accessibilityIdentifier: "settings.help.notifications"
                )
            ) {
                SettingsSwitchRow(
                    "Needs my input, such as a permission prompt",
                    accessibilityIdentifier: "settings.notifiesWhenInputNeeded",
                    isOn: Binding(
                        get: { settingsStore.preferences.notifiesWhenInputNeeded },
                        set: { settingsStore.setNotifiesWhenInputNeeded($0) }
                    )
                )
                SettingsRowDivider()
                SettingsSwitchRow(
                    "Finishes its turn",
                    accessibilityIdentifier: "settings.notifiesWhenTurnFinishes",
                    isOn: Binding(
                        get: { settingsStore.preferences.notifiesWhenTurnFinishes },
                        set: { settingsStore.setNotifiesWhenTurnFinishes($0) }
                    )
                )
            }
            if isTurnedOffInSystemSettings {
                Text("Notifications for JustSessions are turned off in System Settings > Notifications.")
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.warningText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
        }
        .task { await readSystemSettings() }
    }

    private func readSystemSettings() async {
        isTurnedOffInSystemSettings = await SystemPermissionChecker().status(of: .notifications) == .notAllowed
    }
}
