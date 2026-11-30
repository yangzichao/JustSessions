import SwiftUI

struct ShownSessionProvidersSection: View {
    let store: ConversationStore

    var body: some View {
        SettingsGroup(
            "Show sessions from",
            help: SettingsRowHelp(
                title: "Hidden CLIs",
                explanation:
                    "When a CLI is off, its sessions leave the sidebar, search, and the filter menu, and New session stops offering it. Its open tabs stay, and its session files are kept.",
                accessibilityIdentifier: "settings.help.shownSessionProviders"
            )
        ) {
            ForEach(ConversationProvider.allCases) { provider in
                if provider != ConversationProvider.allCases.first { SettingsRowDivider() }
                row(for: provider)
            }
        }
    }

    private func row(for provider: ConversationProvider) -> some View {
        SettingsRow {
            HStack(spacing: 10) {
                provider.iconImage(size: InterfaceScale.points(13))
                    .font(ThemeFont.body)
                    .foregroundStyle(ThemeColor(role: .providerText(provider)))
                    .frame(width: InterfaceScale.points(18))
                Text(verbatim: provider.rawValue)
                    .font(ThemeFont.body)
                    .foregroundStyle(ThemePalette.ink)
            }
        } control: {
            Toggle(
                isOn: Binding(
                    get: { !store.hiddenConversationProviders.hides(provider) },
                    set: { store.setHidden(!$0, provider: provider) }
                )
            ) {
                Text(verbatim: provider.rawValue)
            }
            .toggleStyle(ThemedSwitchToggleStyle(showsLabel: false))
            .accessibilityIdentifier("settings.showsSessionsFrom.\(provider.executableName)")
        }
    }
}
