import JustSessionsAppearance
import JustSessionsPhoneProtocol
import SwiftUI

struct MacTabRow: View {
    let tab: PhoneTab
    let availability: MacTabAvailability

    var body: some View {
        HStack(spacing: 10) {
            MacTabIcon(toolName: tab.toolName)
            VStack(alignment: .leading, spacing: 2) {
                Text(tab.title)
                    .font(.body)
                    .foregroundStyle(ThemePalette.ink)
                    .lineLimit(1)
                if let reason = availability.shortReason {
                    reason
                        .font(.footnote)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            SessionStatusMark(status: tab.status)
        }
        .opacity(availability.sessionID == nil ? 0.55 : 1)
        .frame(minHeight: 32)
        .accessibilityElement(children: .combine)
    }
}

struct MacTabIcon: View {
    let toolName: String?

    var body: some View {
        Group {
            if let toolName, let brand = ProviderBrand(rawValue: toolName) {
                ProviderIconView(brand: brand, size: 16)
                    .foregroundStyle(ThemeColor(role: .providerText(brand)))
            } else if let toolName {
                Text(ProviderBadgeMonogram.text(for: toolName))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(ThemePalette.ink)
            } else {
                Image(systemName: "terminal")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ThemePalette.secondaryText)
            }
        }
        .frame(width: 20, height: 20)
        .accessibilityHidden(true)
    }
}
