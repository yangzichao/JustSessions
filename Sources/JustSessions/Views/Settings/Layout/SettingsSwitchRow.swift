import SwiftUI

struct SettingsSwitchRow: View {
    let title: LocalizedStringKey
    var caption: LocalizedStringKey?
    var help: SettingsRowHelp?
    let accessibilityIdentifier: String
    @Binding var isOn: Bool

    init(
        _ title: LocalizedStringKey,
        caption: LocalizedStringKey? = nil,
        help: SettingsRowHelp? = nil,
        accessibilityIdentifier: String,
        isOn: Binding<Bool>
    ) {
        self.title = title
        self.caption = caption
        self.help = help
        self.accessibilityIdentifier = accessibilityIdentifier
        _isOn = isOn
    }

    var body: some View {
        SettingsRow(title, caption: caption, help: help) {
            Toggle(title, isOn: $isOn)
                .toggleStyle(ThemedSwitchToggleStyle(showsLabel: false))
                .accessibilityIdentifier(accessibilityIdentifier)
        }
    }
}
