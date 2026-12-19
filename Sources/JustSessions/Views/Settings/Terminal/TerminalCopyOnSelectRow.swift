import SwiftUI

struct TerminalCopyOnSelectRow: View {
    @ObservedObject var copyOnSelectStore: TerminalCopyOnSelectStore

    var body: some View {
        SettingsSwitchRow(
            "Copy on select",
            help: SettingsRowHelp(
                title: "Copy on select",
                explanation:
                    "Text you select with the mouse in a terminal is copied as you let go. Turn it off to copy only with ⌘C. Open tabs follow the change. A CLI on this Mac that handles the mouse itself, such as Claude Code in fullscreen, OpenCode, or Pi, copies on its own; for Claude Code, turn that off in its /config.",
                accessibilityIdentifier: "settings.help.copyOnSelect"
            ),
            accessibilityIdentifier: "settings.copiesOnSelect",
            isOn: Binding(
                get: { copyOnSelectStore.copiesOnSelect },
                set: { copyOnSelectStore.setCopiesOnSelect($0) }
            )
        )
    }
}
