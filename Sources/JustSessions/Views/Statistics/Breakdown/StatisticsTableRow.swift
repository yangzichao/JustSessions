import SwiftUI

struct StatisticsTableRow: View {
    let title: Text
    var detail: String?
    var provider: ConversationProvider?
    var isTitledByProvider = false
    let amounts: UsageAmounts
    let share: Double
    @Environment(\.locale) private var locale

    var body: some View {
        let format = UsageFormat(locale: locale)

        HStack(spacing: StatisticsTableColumns.spacing) {
            HStack(spacing: 6) {
                if let provider {
                    provider.iconImage(size: InterfaceScale.points(12))
                        .foregroundStyle(provider.tintColor)
                        .frame(width: InterfaceScale.points(14))
                        .accessibilityLabel(Text(verbatim: provider.rawValue))
                        .accessibilityHidden(isTitledByProvider)
                }
                title.layoutPriority(1)
                if let detail {
                    Text(verbatim: detail)
                        .font(ThemeFont.detail)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .truncationMode(.middle)
                        .frame(minWidth: InterfaceScale.points(60), alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            StatisticsShareBar(share: share)
            tokens(format)
                .frame(width: StatisticsTableColumns.tokens, alignment: .trailing)
            cost(format)
                .frame(width: StatisticsTableColumns.cost, alignment: .trailing)
        }
        .font(ThemeFont.callout)
        .monospacedDigit()
        .lineLimit(1)
        .padding(.horizontal, StatisticsTableColumns.horizontalPadding)
        .frame(height: InterfaceScale.points(26))
        .accessibilityElement(children: .combine)
    }

    private var isCountedInCreditsOnly: Bool {
        amounts.kiroCredits > 0 && amounts.tokens.total == 0
    }

    @ViewBuilder private func tokens(_ format: UsageFormat) -> some View {
        if isCountedInCreditsOnly {
            Text(verbatim: "–").foregroundStyle(ThemePalette.secondaryText)
        } else {
            Text(verbatim: format.tokens(amounts.tokens.total))
        }
    }

    @ViewBuilder private func cost(_ format: UsageFormat) -> some View {
        if isCountedInCreditsOnly {
            Text("\(format.credits(amounts.kiroCredits)) credits")
        } else if amounts.costInUSD == 0, amounts.unpricedTokenCount > 0 {
            Text("Unknown").foregroundStyle(ThemePalette.secondaryText)
        } else {
            Text(verbatim: format.cost(amounts.costInUSD))
        }
    }
}

extension StatisticsTableRow {
    init(row: StatisticsRows.Row, share: Double) {
        self.init(
            title: row.title, detail: row.detail, provider: row.provider, isTitledByProvider: row.isTitledByProvider,
            amounts: row.amounts, share: share)
    }
}
