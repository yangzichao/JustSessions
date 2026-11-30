import SwiftUI

struct SettingsPageLayout<Accessory: View, Content: View>: View {
    let title: LocalizedStringKey
    var help: SettingsRowHelp?
    @ViewBuilder let accessory: () -> Accessory
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(title)
                    .font(ThemeFont.title)
                    .foregroundStyle(ThemePalette.ink)
                    .accessibilityAddTraits(.isHeader)
                if let help {
                    HelpPopoverButton(title: help.title, explanation: help.explanation)
                        .accessibilityIdentifier(help.accessibilityIdentifier)
                }
                Spacer(minLength: 12)
                accessory()
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension SettingsPageLayout where Accessory == EmptyView {
    init(title: LocalizedStringKey, help: SettingsRowHelp? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.init(title: title, help: help, accessory: { EmptyView() }, content: content)
    }
}
