import Foundation
import Testing

@testable import JustSessions

struct PlanLimitResetFormatTests {
    private let noonOnWednesday = Date(timeIntervalSince1970: 1_798_632_000)

    private func text(hoursLater: Double) -> String {
        PlanLimitResetFormat.text(
            for: noonOnWednesday.addingTimeInterval(hoursLater * 3_600), now: noonOnWednesday, locale: Locale(identifier: "en_US"),
            timeZone: .gmt
        ).replacingOccurrences(of: "\u{202F}", with: " ")
    }

    @Test func namesTheDayOnlyWhenItIsNotToday() {
        #expect(text(hoursLater: 2) == "2:00 PM")
        #expect(text(hoursLater: 14) == "Thu 2:00 AM")
        #expect(text(hoursLater: 24 * 6) == "Tue 12:00 PM")
        #expect(text(hoursLater: 24 * 7) == "Jan 6 at 12:00 PM")
    }

    @Test(arguments: [(0.79, PlanLimitSeverity.normal), (0.8, .nearlyUsedUp), (1, .usedUp), (1.2, .usedUp)])
    func warnsFromFourFifthsOn(usedFraction: Double, severity: PlanLimitSeverity) {
        #expect(PlanLimitSeverity(usedFraction: usedFraction) == severity)
    }
}
