import SwiftUI

struct StatisticsTableHeader: View {
    var body: some View {
        HStack(spacing: StatisticsTableColumns.spacing) {
            Text("Name")
                .frame(maxWidth: .infinity, alignment: .leading)
            Color.clear.frame(width: StatisticsTableColumns.share, height: 1)
            Text("Tokens")
                .frame(width: StatisticsTableColumns.tokens, alignment: .trailing)
            Text("Cost")
                .frame(width: StatisticsTableColumns.cost, alignment: .trailing)
        }
        .font(ThemeFont.fieldLabel)
        .foregroundStyle(ThemePalette.secondaryText)
        .padding(.horizontal, StatisticsTableColumns.horizontalPadding)
        .padding(.vertical, 6)
    }
}
