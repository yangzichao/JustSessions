import SwiftUI

struct HelpRandomTipsToggle: View {
    @ObservedObject var tipsStore: RandomTipsStore = .shared

    var body: some View {
        SettingsSwitchRow(
            "Show a tip in the sidebar each time JustSessions opens",
            help: SettingsRowHelp(
                title: "Tips",
                explanation:
                    "The bottom of the sidebar shows a random tip about something you may not have tried. → shows another, and × hides it until JustSessions opens again.",
                accessibilityIdentifier: "help.help.random-tips"
            ),
            accessibilityIdentifier: "help.shows-random-tips",
            isOn: Binding(
                get: { tipsStore.showsTips },
                set: { tipsStore.setShowsTips($0) }
            )
        )
    }
}
