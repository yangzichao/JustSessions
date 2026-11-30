import SwiftUI

struct HelpTourSection: View {
    @Environment(\.startOnboardingTour) private var startOnboardingTour
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(
                    "The tour points at the main controls in the window. Afterwards, tips show again the first time you use each part, such as tabs or split view."
                )
                .font(ThemeFont.body)
                .fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .firstTextBaseline, spacing: 16) {
                    Button("Take the tour") {
                        dismiss()
                        startOnboardingTour()
                    }
                    .buttonStyle(QuietBorderedButtonStyle())
                    .accessibilityIdentifier("help.take-the-tour")
                    Link("User guide ↗", destination: AppLinks.userGuideURL)
                        .buttonStyle(ThemePlainButtonStyle(verticalPadding: 2))
                        .accessibilityIdentifier("help.user-guide")
                }
                .font(ThemeFont.callout)
            }
            .padding(.horizontal, SettingsRowMetrics.horizontalPadding)
            .padding(.vertical, SettingsRowMetrics.verticalPadding + 4)
            SettingsRowDivider()
            HelpRandomTipsToggle()
        }
    }
}
