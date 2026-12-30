import Foundation

enum CompactRelativeTimeFormatter {
    static func string(
        for date: Date,
        relativeTo now: Date,
        calendar: Calendar = .autoupdatingCurrent,
        locale: Locale
    ) -> String {
        let elapsedSeconds = now.timeIntervalSince(date)
        let secondsPerMinute: TimeInterval = 60
        let secondsPerHour = 60 * secondsPerMinute
        let secondsPerDay = 24 * secondsPerHour

        if elapsedSeconds < secondsPerMinute { return AppLocalization.string("now", in: locale) }
        if elapsedSeconds < secondsPerHour { return "\(Int(elapsedSeconds / secondsPerMinute))m" }
        if elapsedSeconds < secondsPerDay { return "\(Int(elapsedSeconds / secondsPerHour))h" }
        if elapsedSeconds < 7 * secondsPerDay { return "\(Int(elapsedSeconds / secondsPerDay))d" }

        let dateStyle = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        if calendar.isDate(date, equalTo: now, toGranularity: .year) {
            return date.formatted(dateStyle.month(.abbreviated).day())
        }
        return date.formatted(dateStyle.year(.twoDigits).month(.defaultDigits).day())
    }
}
