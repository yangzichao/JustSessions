import SwiftUI

struct PairedPhoneRow: View {
    @Environment(\.locale) private var locale
    @ObservedObject var service: PhoneAccessService
    let phone: PairedPhone
    @State private var isConfirmingRemoval = false

    var body: some View {
        SettingsRow(
            label: {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(isConnected ? ThemePalette.live : Color.clear)
                            .overlay(Circle().stroke(ThemePalette.hairline, lineWidth: isConnected ? 0 : 1))
                            .frame(width: 7, height: 7)
                        Text(phone.name)
                            .font(ThemeFont.body)
                            .foregroundStyle(ThemePalette.ink)
                    }
                    Text(caption)
                        .font(ThemeFont.detail)
                        .foregroundStyle(ThemePalette.secondaryText)
                }
            },
            control: {
                HStack(spacing: 12) {
                    Toggle("Can type", isOn: Binding(get: { phone.canType }, set: { service.setCanType($0, forPhoneWithID: phone.id) }))
                        .toggleStyle(ThemedCheckboxToggleStyle())
                        .accessibilityIdentifier("settings.phoneAccess.canType")
                    Button("Remove…") { isConfirmingRemoval = true }
                        .buttonStyle(QuietBorderedButtonStyle())
                        .accessibilityIdentifier("settings.phoneAccess.removePhone")
                }
            }
        )
        .alert("Remove “\(phone.name)”?", isPresented: $isConfirmingRemoval) {
            Button("Remove", role: .destructive) { service.removePhone(withID: phone.id) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The phone disconnects now and has to pair again to use this Mac.")
        }
    }

    private var isConnected: Bool {
        service.connectedPhoneIDs.contains(phone.id)
    }

    private var caption: LocalizedStringKey {
        if isConnected { return "Connected" }
        guard let lastConnectedAt = phone.lastConnectedAt else { return "Never connected" }
        return "Last connected \(lastConnectedAt.formatted(.relative(presentation: .named).locale(locale)))"
    }
}
