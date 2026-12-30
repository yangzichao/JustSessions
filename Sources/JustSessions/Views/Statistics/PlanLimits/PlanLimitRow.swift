import SwiftUI

struct PlanLimitRow: View {
    let provider: ConversationProvider
    let isFirstOfProvider: Bool
    let window: PlanLimits.Window
    @Environment(\.locale) private var locale

    var body: some View {
        let severity = PlanLimitSeverity(usedFraction: window.usedFraction)

        HStack(spacing: StatisticsTableColumns.spacing) {
            PlanLimitProviderLabel(provider: provider, isShown: isFirstOfProvider)
            HStack(spacing: 6) {
                window.length.title
                if let scope = window.scope {
                    Text(verbatim: scope)
                        .font(ThemeFont.detail)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .truncationMode(.middle)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            StatisticsShareBar(share: window.usedFraction, fill: severity.barFill)
            Text("\(window.usedFraction.formatted(.percent.precision(.fractionLength(0)).locale(locale))) used")
                .foregroundStyle(severity.textColor)
                .frame(width: InterfaceScale.points(70), alignment: .trailing)
            resetTime
                .font(ThemeFont.detail)
                .foregroundStyle(ThemePalette.secondaryText)
                .frame(width: InterfaceScale.points(130), alignment: .trailing)
        }
        .font(ThemeFont.callout)
        .monospacedDigit()
        .lineLimit(1)
        .padding(.horizontal, StatisticsTableColumns.horizontalPadding)
        .frame(height: InterfaceScale.points(22))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var resetTime: some View {
        if let resetsAt = window.resetsAt {
            Text("Resets \(PlanLimitResetFormat.text(for: resetsAt, locale: locale.withDateSettingsOfThisMac))")
        }
    }
}

extension PlanLimits.Length {
    fileprivate var title: Text {
        switch self {
        case .week: Text("Week")
        case .hours(let count): Text("\(count) hours")
        case .days(let count): Text("\(count) days")
        case .named(let name): Text(verbatim: name)
        }
    }
}
