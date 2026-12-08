import JustSessionsPhoneProtocol
import SwiftUI

struct PhoneAccessSettingsView: View {
    @ObservedObject var service: PhoneAccessService

    var body: some View {
        SettingsPageLayout(title: "Phone access") {
            SettingsGroup(
                footer: "Your iPhone reaches this Mac on the same Wi-Fi, over Tailscale, or over your own VPN. No account is needed."
            ) {
                SettingsSwitchRow(
                    "Let paired phones use this Mac",
                    caption: statusCaption,
                    accessibilityIdentifier: "settings.phoneAccess.enabled",
                    isOn: Binding(get: { service.isEnabled }, set: { service.setEnabled($0) })
                )
                SettingsRowDivider()
                SettingsSwitchRow(
                    "Keep this Mac awake while on power",
                    caption: "A sleeping Mac can't answer the phone or send it notifications.",
                    accessibilityIdentifier: "settings.phoneAccess.keepsMacAwake",
                    isOn: Binding(get: { service.keepsMacAwake }, set: { service.setKeepsMacAwake($0) })
                )
            }
            if service.isEnabled {
                PhonePairingSection(service: service)
                if !service.pairedPhones.isEmpty {
                    SettingsGroup("Paired phones") {
                        ForEach(Array(service.pairedPhones.enumerated()), id: \.element.id) { index, phone in
                            if index > 0 { SettingsRowDivider() }
                            PairedPhoneRow(service: service, phone: phone)
                        }
                    }
                }
            }
        }
    }

    private var statusCaption: LocalizedStringKey? {
        switch service.status {
        case .off: nil
        case .starting: "Starting…"
        case .listening: "Listening on port \(String(PhoneAccessConstants.defaultPort))"
        case .failed(let message): "Couldn't start: \(message)"
        }
    }
}
