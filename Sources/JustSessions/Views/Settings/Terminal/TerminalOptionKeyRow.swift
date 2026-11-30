import SwiftUI

struct TerminalOptionKeyRow: View {
    @ObservedObject var optionKeyStore: TerminalOptionKeyStore

    var body: some View {
        SettingsSwitchRow(
            "Use Option as Meta",
            help: SettingsRowHelp(
                title: "Option key",
                explanation:
                    "Option with a key sends Esc and that key, which shells and CLIs read as Alt shortcuts. Turn it off to type the characters your keyboard layout keeps behind Option, such as brackets, braces, or the pipe. Open tabs follow the change.",
                accessibilityIdentifier: "settings.help.optionKey"
            ),
            accessibilityIdentifier: "settings.optionIsMeta",
            isOn: Binding(
                get: { optionKeyStore.optionIsMeta },
                set: { optionKeyStore.setOptionIsMeta($0) }
            )
        )
    }
}
