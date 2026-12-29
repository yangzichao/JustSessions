import Foundation

enum UsageChartInterval: Equatable, Sendable {
    case day
    case week
    case month

    private static let mostDayBars: Int64 = 100
    private static let mostWeekBars: Int64 = 100
    /// 1 January 1970 was a Thursday, so a week that starts on a Monday starts this many days before a multiple of 7.
    private static let daysFromMondayToFirstDay: Int64 = 3

    static func fitting(from firstDay: UsageDay, through lastDay: UsageDay) -> UsageChartInterval {
        let dayCount = lastDay.number - firstDay.number + 1
        if dayCount <= mostDayBars { return .day }
        return dayCount <= mostWeekBars * 7 ? .week : .month
    }

    func start(of day: UsageDay) -> UsageDay {
        switch self {
        case .day: return day
        case .week:
            let daysSinceMonday = (day.number + Self.daysFromMondayToFirstDay) % 7
            return day.advanced(by: -(daysSinceMonday >= 0 ? daysSinceMonday : daysSinceMonday + 7))
        case .month:
            let dayOfMonth = Calendar.gmt.component(.day, from: day.midnightInGMT)
            return day.advanced(by: 1 - Int64(dayOfMonth))
        }
    }

    func next(after start: UsageDay) -> UsageDay {
        switch self {
        case .day: start.advanced(by: 1)
        case .week: start.advanced(by: 7)
        case .month: self.start(of: start.advanced(by: 31))
        }
    }
}

extension Calendar {
    static let gmt: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}
