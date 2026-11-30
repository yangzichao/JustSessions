import SwiftUI

struct AppearanceSettingsView: View {
    let appAppearanceStore: AppAppearanceStore
    let appThemeStore: AppThemeStore
    let terminalAppearanceStore: TerminalAppearanceStore

    var body: some View {
        SettingsPageLayout(title: "Appearance") {
            SettingsGroup {
                SettingsRow("Appearance") {
                    AppAppearanceModePicker(appAppearanceStore: appAppearanceStore)
                }
                SettingsRowDivider()
                InterfaceSizeRow()
            }
            SettingsGroup("Theme") {
                AppThemePicker(appThemeStore: appThemeStore, terminalAppearanceStore: terminalAppearanceStore)
                    .padding(SettingsRowMetrics.horizontalPadding)
                SettingsRowDivider()
                AppThemeColorsEditor(appThemeStore: appThemeStore)
                    .padding(.horizontal, SettingsRowMetrics.horizontalPadding)
                    .padding(.vertical, SettingsRowMetrics.verticalPadding)
            }
        }
    }
}
