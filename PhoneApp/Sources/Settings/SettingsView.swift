import SwiftUI

struct SettingsView: View {
    let connection: MacConnectionModel
    let onUnpair: () -> Void
    @AppStorage(AppLockModel.requiresFaceIDKey) private var requiresFaceID = true
    @State private var unpairConfirmationIsPresented = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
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
                    Toggle("Require Face ID", isOn: $requiresFaceID)
                } footer: {
                    Text("JustSessions locks when your iPhone locks, and Face ID or your passcode opens it again.")
                }
                Section {
                    Button("Unpair from \(connection.pairedMac.macName)", role: .destructive) {
                        unpairConfirmationIsPresented = true
                    }
                } footer: {
                    Text(
                        "The Mac forgets this iPhone too when it can be reached. Otherwise, remove it on the Mac in Settings → Phone access."
                    )
                }
                Section("About") {
                    LabeledContent("Version", value: AppVersion.current)
                }
            }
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
                Text("This iPhone stops showing sessions and notifications from this Mac. To connect again, pair from the Mac.")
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
