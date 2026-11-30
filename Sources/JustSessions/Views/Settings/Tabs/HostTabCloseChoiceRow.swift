import SwiftUI

struct HostTabCloseChoiceRow: View {
    let host: SessionHost
    @ObservedObject var tabCloseChoiceSettingsStore: TabCloseChoiceSettingsStore

    var body: some View {
        SettingsRow {
            SettingsRowLabel(title: hostName)
        } control: {
            Picker(
                selection: Binding(
                    get: { tabCloseChoiceSettingsStore.choice(for: host) },
                    set: { tabCloseChoiceSettingsStore.setChoice($0, for: host) }
                )
            ) {
                Text("Ask each time").tag(TabCloseChoice.askEachTime)
                Text("Keep running").tag(TabCloseChoice.keepRunning)
                Text("End session").tag(TabCloseChoice.endSession)
            } label: {
                hostName
            }
            .labelsHidden()
            .fixedSize()
            .accessibilityIdentifier(accessibilityIdentifier)
        }
    }

    private var hostName: Text {
        host == .thisMac ? Text("This Mac") : Text(verbatim: host.displayName)
    }

    private var accessibilityIdentifier: String {
        host.sshDestination.map { "settings.tabCloseChoice.ssh.\($0)" } ?? "settings.tabCloseChoice.thisMac"
    }
}
