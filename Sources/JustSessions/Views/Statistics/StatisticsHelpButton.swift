import SwiftUI

struct StatisticsHelpButton: View {
    private let checkDate = ModelPriceList.bundled.checkedAt.formatted(.iso8601.year().month().day())

    var body: some View {
        HelpPopoverButton(
            title: "How usage is counted",
            explanation: """
                Plan limits are what each CLI's provider says now, for the account signed in on this Mac.

                Counts come from the session files each CLI saves. Cost is what the same tokens cost at the providers' API prices, \
                unless the CLI saved its own cost. A subscription doesn't bill it.

                Claude prices come from Claude Code's own list on this Mac when that is newer than the app's. Other prices were \
                checked on \(checkDate).

                Codex credits are estimated from the same tokens. Kiro CLI credits are the ones it saved.

                Sessions you delete stay counted. For SSH hosts, subagents of Claude Code and OpenCode and archived Codex sessions \
                aren't counted.
                """
        )
        .accessibilityIdentifier("statistics.help")
    }
}
