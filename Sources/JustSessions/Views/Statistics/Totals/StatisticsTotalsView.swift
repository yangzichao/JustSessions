import SwiftUI

struct StatisticsTotalsView: View {
    let summary: UsageSummary
    @Environment(\.locale) private var locale

    private var unpricedModelNames: String {
        summary.unpricedModels.prefix(3)
            .map { $0.isEmpty ? AppLocalization.string("Unknown model") : $0 }.joined(separator: ", ")
    }

    var body: some View {
        let format = UsageFormat(locale: locale)
        let total = summary.total

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                StatisticsTile(title: Text("Cost at API prices"), value: format.cost(total.costInUSD))
                    .accessibilityIdentifier("statistics.cost")
                StatisticsTile(title: Text("Tokens"), value: format.tokens(total.tokens.total))
                    .accessibilityIdentifier("statistics.tokens")
                if total.codexCredits > 0 {
                    StatisticsTile(title: Text("Codex credits"), value: format.credits(total.codexCredits))
                }
                if total.kiroCredits > 0 {
                    StatisticsTile(title: Text("Kiro CLI credits"), value: format.credits(total.kiroCredits))
                }
                StatisticsTile(title: Text("Sessions"), value: format.count(Int64(summary.sessionCount)))
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 2) {
                Text(
                    "Input \(format.tokens(total.tokens.uncachedInput)) · Cache reads \(format.tokens(total.tokens.cacheRead)) · Cache writes \(format.tokens(total.tokens.allCacheWrites)) · Output \(format.tokens(total.tokens.output)) · Responses \(format.count(total.responseCount))"
                )
                if total.unpricedTokenCount > 0 {
                    Text(
                        "The cost leaves out \(format.tokens(total.unpricedTokenCount)) tokens of models without a known price: \(unpricedModelNames)"
                    )
                }
            }
            .font(ThemeFont.detail)
            .foregroundStyle(ThemePalette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
