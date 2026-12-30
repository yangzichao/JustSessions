import Foundation

struct PlanLimits: Equatable, Sendable {
    struct Window: Equatable, Sendable {
        let length: Length
        /// What the window covers when that isn't everything the plan includes, such as one model.
        let scope: String?
        let usedFraction: Double
        let resetsAt: Date?
    }

    enum Length: Hashable, Sendable {
        case hours(Int)
        case days(Int)
        /// As the CLI names it, when the app doesn't know that name.
        case named(String)

        static let week = days(7)

        init?(minutes: Int64) {
            let minutesInAnHour: Int64 = 60
            let minutesInADay = 24 * minutesInAnHour
            guard minutes >= minutesInAnHour, minutes < 366 * minutesInADay else { return nil }
            self =
                minutes.isMultiple(of: minutesInADay)
                ? .days(Int(minutes / minutesInADay)) : .hours(Int((Double(minutes) / Double(minutesInAnHour)).rounded()))
        }
    }

    let windows: [Window]
}
