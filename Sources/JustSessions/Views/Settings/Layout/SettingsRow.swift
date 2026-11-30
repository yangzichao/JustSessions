import SwiftUI

@MainActor
enum SettingsRowMetrics {
    static let horizontalPadding: CGFloat = 14
    static var verticalPadding: CGFloat { InterfaceScale.points(10) }
    static var minimumHeight: CGFloat { InterfaceScale.points(44) }
}

struct SettingsRow<Label: View, Control: View>: View {
    @ViewBuilder let label: () -> Label
    @ViewBuilder let control: () -> Control

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            label()
                .frame(maxWidth: .infinity, alignment: .leading)
            control()
                .fixedSize()
        }
        .padding(.horizontal, SettingsRowMetrics.horizontalPadding)
        .padding(.vertical, SettingsRowMetrics.verticalPadding)
        .frame(minHeight: SettingsRowMetrics.minimumHeight)
    }
}

extension SettingsRow where Label == SettingsRowLabel {
    init(
        _ title: LocalizedStringKey,
        caption: LocalizedStringKey? = nil,
        help: SettingsRowHelp? = nil,
        @ViewBuilder control: @escaping () -> Control
    ) {
        self.init(label: { SettingsRowLabel(title: Text(title), caption: caption, help: help) }, control: control)
    }
}

struct SettingsRowHelp {
    let title: LocalizedStringKey
    let explanation: LocalizedStringKey
    let accessibilityIdentifier: String
}

struct SettingsRowLabel: View {
    let title: Text
    var caption: LocalizedStringKey?
    var help: SettingsRowHelp?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                title
                    .font(ThemeFont.body)
                    .foregroundStyle(ThemePalette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let help {
                    HelpPopoverButton(title: help.title, explanation: help.explanation)
                        .accessibilityIdentifier(help.accessibilityIdentifier)
                        .padding(.vertical, -4)
                }
            }
            if let caption {
                Text(caption)
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
