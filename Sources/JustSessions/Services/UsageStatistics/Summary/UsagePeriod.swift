enum UsagePeriod: String, CaseIterable, Identifiable, Sendable {
    case today
    case last7Days
    case last30Days
    case last90Days
    case allTime

    var id: Self { self }

    private var dayCount: Int64? {
        switch self {
        case .today: 1
        case .last7Days: 7
        case .last30Days: 30
        case .last90Days: 90
        case .allTime: nil
        }
    }

    func firstDay(endingOn today: UsageDay) -> UsageDay? {
        dayCount.map { today.advanced(by: 1 - $0) }
    }
}
