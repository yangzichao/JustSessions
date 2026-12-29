import SwiftUI

struct StatisticsTile: View {
    let title: Text
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            title
                .font(ThemeFont.detail)
                .foregroundStyle(ThemePalette.secondaryText)
            Text(verbatim: value)
                .font(ThemeFont.title)
                .textSelection(.enabled)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(ThemePalette.raisedSurface, in: RoundedRectangle(.card))
        .overlay(RoundedRectangle(.card).stroke(ThemePalette.hairline, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
