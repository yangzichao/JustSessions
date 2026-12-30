import SwiftUI

struct PlanLimitProviderLabel: View {
    let provider: ConversationProvider
    let isShown: Bool

    var body: some View {
        HStack(spacing: 6) {
            provider.iconImage(size: InterfaceScale.points(12))
                .foregroundStyle(provider.tintColor)
                .frame(width: InterfaceScale.points(14))
            Text(verbatim: provider.rawValue)
                .font(ThemeFont.callout)
        }
        .frame(width: InterfaceScale.points(120), alignment: .leading)
        .opacity(isShown ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: provider.rawValue))
    }
}
