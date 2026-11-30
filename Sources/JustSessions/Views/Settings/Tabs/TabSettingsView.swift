import SwiftUI

struct TabSettingsView: View {
    let hosts: [SessionHost]
    @ObservedObject var tabCloseChoiceSettingsStore: TabCloseChoiceSettingsStore
    @ObservedObject var plainTerminalCloseChoiceSettingsStore: PlainTerminalCloseChoiceSettingsStore
    let fileLinkClickSettingsStore: FileLinkClickSettingsStore
    let editorStore: ExternalEditorStore

    var body: some View {
        SettingsPageLayout(title: "Tabs") {
            SettingsGroup(
                "When you close a CLI tab",
                help: SettingsRowHelp(
                    title: "Closing tabs",
                    explanation:
                        "Each host has its own choice for tabs whose CLI can keep running in tmux there. A terminal's shell always ends with its tab. Don't ask again in the close dialog sets these too.",
                    accessibilityIdentifier: "settings.help.closingTabs"
                )
            ) {
                ForEach(hosts) { host in
                    if host != hosts.first { SettingsRowDivider() }
                    HostTabCloseChoiceRow(host: host, tabCloseChoiceSettingsStore: tabCloseChoiceSettingsStore)
                }
            }

            SettingsGroup {
                SettingsRow("When you close a terminal") {
                    Picker(
                        "When you close a terminal",
                        selection: Binding(
                            get: { plainTerminalCloseChoiceSettingsStore.choice },
                            set: { plainTerminalCloseChoiceSettingsStore.setChoice($0) }
                        )
                    ) {
                        Text("Ask each time").tag(PlainTerminalCloseChoice.askEachTime)
                        Text("Close without asking").tag(PlainTerminalCloseChoice.closeWithoutAsking)
                    }
                    .labelsHidden()
                    .fixedSize()
                    .accessibilityIdentifier("settings.plainTerminalCloseChoice")
                }
                SettingsRowDivider()
                FileLinkClickChoiceRow(fileLinkClickSettingsStore: fileLinkClickSettingsStore, editorStore: editorStore)
            }
        }
    }
}
