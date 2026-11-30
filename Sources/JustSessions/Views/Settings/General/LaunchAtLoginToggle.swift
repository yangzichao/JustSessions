import AppKit
import ServiceManagement
import SwiftUI

struct LaunchAtLoginToggle: View {
    @ObservedObject var settingsStore: LaunchAtLoginSettingsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsSwitchRow(
                "Launch JustSessions at login",
                accessibilityIdentifier: "settings.launchAtLogin",
                isOn: Binding(
                    get: { settingsStore.launchesAtLogin },
                    set: { settingsStore.setLaunchesAtLogin($0) }
                )
            )

            if settingsStore.status == .requiresApproval {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("Allow JustSessions in macOS Login Items to finish enabling automatic launch.")
                        .font(ThemeFont.detail)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Open Login Items Settings") {
                        settingsStore.openSystemSettings()
                    }
                    .buttonStyle(QuietBorderedButtonStyle())
                    .controlSize(.small)
                }
                .padding(.horizontal, SettingsRowMetrics.horizontalPadding)
                .padding(.bottom, SettingsRowMetrics.verticalPadding)
            }

            if let errorDescription = settingsStore.errorDescription {
                Text("Could not change launch at login: \(errorDescription)")
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.errorText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, SettingsRowMetrics.horizontalPadding)
                    .padding(.bottom, SettingsRowMetrics.verticalPadding)
            }
        }
        .onAppear { settingsStore.refreshStatus() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            settingsStore.refreshStatus()
        }
    }
}
