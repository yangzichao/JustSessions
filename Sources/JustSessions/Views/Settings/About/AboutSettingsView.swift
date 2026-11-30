import SwiftUI

struct AboutSettingsView: View {
    let onCheckForUpdates: () -> Void
    private let environment = FeedbackEnvironment.current

    var body: some View {
        SettingsPageLayout(title: "About") {
            SettingsCard {
                HStack(spacing: 14) {
                    JustSessionsMark()
                        .frame(width: InterfaceScale.points(44), height: InterfaceScale.points(44))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: "JustSessions")
                            .font(ThemeFont.heading)
                            .foregroundStyle(ThemePalette.ink)
                        Text(verbatim: environment.summary)
                            .font(ThemeFont.detail)
                            .foregroundStyle(ThemePalette.secondaryText)
                            .textSelection(.enabled)
                    }
                    Spacer(minLength: 12)
                    Button("Check for updates", action: onCheckForUpdates)
                        .buttonStyle(QuietBorderedButtonStyle())
                        .accessibilityIdentifier("settings.checkForUpdates")
                }
                .padding(SettingsRowMetrics.horizontalPadding)
            }
            AboutLinksSection(environment: environment)
        }
    }
}
