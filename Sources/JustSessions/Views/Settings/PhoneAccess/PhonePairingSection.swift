import SwiftUI

struct PhonePairingSection: View {
    @ObservedObject var service: PhoneAccessService

    var body: some View {
        SettingsGroup("Pair a phone") {
            if let pending = service.pendingPairing {
                SettingsRow("“\(pending.deviceName)” wants to use this Mac") {
                    HStack(spacing: 8) {
                        Button("Deny") { service.answerPendingPairing(allowing: false) }
                            .buttonStyle(QuietBorderedButtonStyle())
                            .accessibilityIdentifier("settings.phoneAccess.denyPairing")
                        Button("Allow") { service.answerPendingPairing(allowing: true) }
                            .buttonStyle(ThemeProminentButtonStyle())
                            .accessibilityIdentifier("settings.phoneAccess.allowPairing")
                    }
                }
            } else if let offer = service.pairingOffer, let link = service.pairingLink(for: offer) {
                HStack(alignment: .top, spacing: 16) {
                    PairingQRCodeImage(text: link.url.absoluteString)
                        .frame(width: 180, height: 180)
                        .accessibilityIdentifier("settings.phoneAccess.pairingCode")
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Scan this code with the JustSessions app on your iPhone.")
                            .font(ThemeFont.body)
                            .foregroundStyle(ThemePalette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Text("Works once, for \(PairingTimeRemaining.text(until: offer.expiresAt, now: context.date)).")
                                .font(ThemeFont.detail)
                                .foregroundStyle(ThemePalette.secondaryText)
                        }
                        if !service.networkAddresses.isEmpty {
                            Text("Addresses: \(service.networkAddresses.map(\.address).joined(separator: ", "))")
                                .font(ThemeFont.detail)
                                .foregroundStyle(ThemePalette.secondaryText)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Button("Cancel") { service.hidePairingOffer() }
                            .buttonStyle(QuietBorderedButtonStyle())
                    }
                }
                .padding(SettingsRowMetrics.horizontalPadding)
            } else {
                SettingsRow("Show a code for your iPhone to scan", caption: "The phone asks to pair, and you allow it here.") {
                    Button("Show Code") { service.showPairingOffer() }
                        .buttonStyle(QuietBorderedButtonStyle())
                        .disabled(service.status != .listening)
                        .accessibilityIdentifier("settings.phoneAccess.showPairingCode")
                }
            }
        }
    }
}

enum PairingTimeRemaining {
    static func text(until expiry: Date, now: Date) -> String {
        let seconds = max(0, Int(expiry.timeIntervalSince(now).rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
