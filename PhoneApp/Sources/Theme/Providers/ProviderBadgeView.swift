import JustSessionsAppearance
import SwiftUI

struct ProviderBadgeView: View {
    let toolName: String
    var size: CGFloat = 38

    var body: some View {
        let brand = ProviderBrand(rawValue: toolName)
        RoundedRectangle(.card)
            .fill(ThemeColor(role: .selectedRow(brand)))
            .frame(width: size, height: size)
            .overlay {
                if let brand {
                    ProviderIconView(brand: brand, size: size * 0.5)
                        .foregroundStyle(ThemeColor(role: .providerText(brand)))
                } else {
                    Text(ProviderBadgeMonogram.text(for: toolName))
                        .font(.system(size: size * 0.4, weight: .semibold, design: .rounded))
                        .foregroundStyle(ThemePalette.ink)
                }
            }
            .accessibilityHidden(true)
    }
}

enum ProviderBadgeMonogram {
    static func text(for toolName: String) -> String {
        let firstWord = toolName.split(separator: " ").first.map(String.init) ?? toolName
        guard let first = firstWord.first else { return "?" }
        return String(first).uppercased() + firstWord.dropFirst().prefix(1).lowercased()
    }
}
