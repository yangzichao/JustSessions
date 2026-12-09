import SwiftUI

struct SettingsView: View {
    let connection: MacConnectionModel
    let onUnpair: () -> Void
    @AppStorage(AppLockModel.requiresUnlockKey) private var requiresUnlock = true
    @State private var unpairConfirmationIsPresented = false
    private let unlockMethod = DeviceUnlockMethod.current
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section("Mac") {
                        LabeledContent("Name", value: connection.pairedMac.macName)
                        LabeledContent("Connection") {
                            SettingsConnectionValue(state: connection.connectionState)
                        }
                        LabeledContent("Typing") {
                            Text(connection.canType ? "Allowed" : "View only")
                        }
                    }
                    Section {
                        Toggle(unlockMethod.requireToggleLabel, isOn: $requiresUnlock)
                            .toggleStyle(ThemedSwitchToggleStyle())
                    } footer: {
                        Text(unlockMethod.lockExplanation(deviceModel: ThisDevice.model))
                    }
                    Section {
                        Button("Unpair from \(connection.pairedMac.macName)", role: .destructive) {
                            unpairConfirmationIsPresented = true
                        }
                    } footer: {
                        Text(
                            "The Mac forgets this \(ThisDevice.model) too when it can be reached. Otherwise, remove it on the Mac in Settings → Phone access."
                        )
                    }
                    Section("About") {
                        LabeledContent("Version", value: AppVersion.current)
                    }
                }
                .listRowBackground(ThemePalette.raisedSurface.color)
            }
            .scrollContentBackground(.hidden)
            .background(ThemePalette.sidebarSurface)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Unpair from \(connection.pairedMac.macName)?", isPresented: $unpairConfirmationIsPresented, titleVisibility: .visible
            ) {
                Button("Unpair", role: .destructive) {
                    dismiss()
                    onUnpair()
                }
            } message: {
                Text(
                    "This \(ThisDevice.model) stops showing sessions and notifications from this Mac. To connect again, pair from the Mac.")
            }
        }
    }
}

struct SettingsConnectionValue: View {
    let state: MacConnectionState

    var body: some View {
        switch state {
        case .connected(let route): Text(route.displayName)
        case .connecting: Text("Connecting")
        case .unreachable: Text("Can't reach the Mac")
        case .notTrusted: Text("Not trusted any more")
        }
    }
}
