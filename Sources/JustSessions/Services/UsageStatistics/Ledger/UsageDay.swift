import Foundation

/// A calendar day where the response was counted, as days since 1 January 1970.
struct UsageDay: Hashable, Comparable, Sendable {
    private static let secondsInADay: Int64 = 86_400

    let number: Int64

    init(number: Int64) {
        self.number = number
    }

    init(containing secondsSince1970: Int64, in timeZone: TimeZone) {
        let offset = timeZone.secondsFromGMT(for: Date(timeIntervalSince1970: TimeInterval(secondsSince1970)))
        let localSeconds = secondsSince1970 + Int64(offset)
        number = Int64((Double(localSeconds) / Double(Self.secondsInADay)).rounded(.down))
    }

    init(containing date: Date, in timeZone: TimeZone) {
        self.init(containing: Int64(date.timeIntervalSince1970.rounded(.down)), in: timeZone)
    }

    static func < (left: Self, right: Self) -> Bool { left.number < right.number }

    func advanced(by days: Int64) -> UsageDay { UsageDay(number: number + days) }

    /// Midnight in GMT, to show with a GMT calendar, which has no days of 23 or 25 hours.
    var midnightInGMT: Date { Date(timeIntervalSince1970: TimeInterval(number * Self.secondsInADay)) }
}
