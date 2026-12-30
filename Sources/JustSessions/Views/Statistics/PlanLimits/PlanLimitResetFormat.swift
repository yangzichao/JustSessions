import Foundation

enum PlanLimitResetFormat {
    static func text(for reset: Date, now: Date = .now, locale: Locale, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar.current
        calendar.timeZone = timeZone
        var format = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone).hour().minute()
        if !calendar.isDate(reset, inSameDayAs: now) {
            let startOfToday = calendar.startOfDay(for: now)
            let isWithinAWeek = calendar.date(byAdding: .day, value: 7, to: startOfToday).map { reset < $0 } ?? false
            format = isWithinAWeek ? format.weekday(.abbreviated) : format.month(.abbreviated).day()
        }
        return reset.formatted(format)
    }
}
