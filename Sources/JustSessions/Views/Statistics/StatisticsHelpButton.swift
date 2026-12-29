import SwiftUI

struct StatisticsHelpButton: View {
    var body: some View {
        HelpPopoverButton(
            title: "How usage is counted",
            explanation: """
                Counts come from the session files each CLI saves. Cost is what the same tokens cost at the providers' API prices, \
                checked on \(ModelPriceList.checkedOn), unless the CLI saved its own cost. A subscription doesn't bill it.

                Codex credits are estimated from the same tokens. Kiro CLI credits are the ones it saved.

                Sessions you delete stay counted. For SSH hosts, subagents of Claude Code and OpenCode and archived Codex sessions \
                aren't counted.
                """
        )
        .accessibilityIdentifier("statistics.help")
    }
}
