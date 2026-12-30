import SwiftUI

struct SessionAgeLabel: View {
    let lastActivity: Date
    @Environment(\.locale) private var locale

    var body: some View {
        TimelineView(.everyMinute) { context in
            Text(CompactRelativeTimeFormatter.string(for: lastActivity, relativeTo: context.date, locale: locale.withDateSettingsOfThisMac))
                .font(ThemeFont.detail.monospacedDigit())
                .foregroundStyle(ThemePalette.tertiaryText)
                .fixedSize()
        }
    }
}
