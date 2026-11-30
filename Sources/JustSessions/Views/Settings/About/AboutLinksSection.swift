import SwiftUI

struct AboutLinksSection: View {
    let environment: FeedbackEnvironment
    @Environment(\.showAppWideSheet) private var showAppWideSheet

    var body: some View {
        SettingsGroup(footer: "Feedback and issues start with these versions filled in.") {
            SettingsLinkRow(title: "Release notes", destination: .page { showAppWideSheet(.releaseNotes) })
                .accessibilityIdentifier("settings.showReleaseNotes")
            SettingsRowDivider()
            SettingsLinkRow(title: "Send feedback", destination: .website(FeedbackLinks.formURL(for: environment)))
                .help("Open the feedback form on the website")
                .accessibilityIdentifier("settings.sendFeedback")
            SettingsRowDivider()
            SettingsLinkRow(title: "Report an issue", destination: .website(FeedbackLinks.gitHubIssueURL(for: environment)))
                .help("Open a new issue on GitHub")
                .accessibilityIdentifier("settings.reportIssue")
        }
        SettingsGroup {
            SettingsLinkRow(title: "Website", destination: .website(AppLinks.websiteURL))
                .help("Open the JustSessions website")
                .accessibilityIdentifier("settings.website")
            SettingsRowDivider()
            SettingsLinkRow(title: "GitHub", destination: .website(AppLinks.gitHubRepositoryURL))
                .help("Open the source code on GitHub")
                .accessibilityIdentifier("settings.gitHub")
        }
    }
}
