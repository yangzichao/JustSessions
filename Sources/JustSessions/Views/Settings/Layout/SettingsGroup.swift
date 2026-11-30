import SwiftUI

struct SettingsGroup<Accessory: View, Content: View>: View {
    let title: LocalizedStringKey?
    var help: SettingsRowHelp?
    var footer: LocalizedStringKey?
    @ViewBuilder let accessory: () -> Accessory
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(title)
                        .font(ThemeFont.callout.weight(.semibold))
                        .foregroundStyle(ThemePalette.secondaryText)
                    if let help {
                        HelpPopoverButton(title: help.title, explanation: help.explanation)
                            .accessibilityIdentifier(help.accessibilityIdentifier)
                            .padding(.vertical, -4)
                    }
                    Spacer(minLength: 12)
                    accessory()
                }
                .padding(.horizontal, 4)
            }
            SettingsCard(content: content)
            if let footer {
                Text(footer)
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
        }
    }
}

extension SettingsGroup where Accessory == EmptyView {
    init(
        _ title: LocalizedStringKey? = nil,
        help: SettingsRowHelp? = nil,
        footer: LocalizedStringKey? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.init(title: title, help: help, footer: footer, accessory: { EmptyView() }, content: content)
    }
}
