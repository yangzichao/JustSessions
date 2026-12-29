import SwiftUI

/// Names the colors, and gives the values of the bar under the pointer.
struct StatisticsChartLegend: View {
    private static let mostNamedProviders = 4

    let columns: UsageChartColumns
    let hoveredInterval: UsageDay?
    let measure: UsageMeasure
    @Environment(\.locale) private var locale

    var body: some View {
        let format = UsageFormat(locale: locale)
        let showsNames = columns.providers.count <= Self.mostNamedProviders

        HStack(spacing: 12) {
            ForEach(columns.providers, id: \.self) { provider in
                let value = format.value(columns.value(of: provider, in: hoveredInterval), of: measure)
                HStack(spacing: 4) {
                    provider.iconImage(size: InterfaceScale.points(11))
                        .foregroundStyle(provider.tintColor)
                    if showsNames { Text(verbatim: provider.rawValue) }
                    Text(verbatim: value)
                        .foregroundStyle(ThemePalette.secondaryText)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: provider.rawValue))
                .accessibilityValue(Text(verbatim: value))
            }
        }
        .font(ThemeFont.detail)
        .lineLimit(1)
        .monospacedDigit()
    }
}
