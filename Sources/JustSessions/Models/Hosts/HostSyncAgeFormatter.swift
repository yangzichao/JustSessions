import Foundation

enum HostSyncAgeFormatter {
    static func string(
        forSyncedAt syncDate: Date,
        relativeTo now: Date,
        calendar: Calendar = .autoupdatingCurrent,
        locale: Locale
    ) -> String {
        let elapsedSeconds = now.timeIntervalSince(syncDate)
        if elapsedSeconds < 60 { return AppLocalization.string("synced just now", in: locale) }
        let age = CompactRelativeTimeFormatter.string(for: syncDate, relativeTo: now, calendar: calendar, locale: locale)
        return elapsedSeconds < 7 * 24 * 60 * 60
            ? AppLocalization.string("synced \(age) ago", in: locale) : AppLocalization.string("synced \(age)", in: locale)
    }
}
