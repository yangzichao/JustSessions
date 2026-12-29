import Foundation

extension UsageChartInterval {
    func title(startingOn day: UsageDay, locale: Locale) -> String {
        let style = Date.FormatStyle(locale: locale, calendar: .gmt, timeZone: .gmt)
        switch self {
        case .day: return day.midnightInGMT.formatted(style.weekday(.abbreviated).month(.abbreviated).day())
        case .week:
            let dayStyle = style.month(.abbreviated).day()
            return day.midnightInGMT.formatted(dayStyle) + " – " + day.advanced(by: 6).midnightInGMT.formatted(dayStyle)
        case .month: return day.midnightInGMT.formatted(style.year().month(.wide))
        }
    }
}
