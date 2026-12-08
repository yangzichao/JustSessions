import Testing

@testable import JustSessions

struct ReconnectScheduleTests {
    @Test func waitsGrowThenSettleAtSixtyThenNinetySeconds() {
        let waits = (1...14).map { ReconnectSchedule.wait(afterFailedRounds: $0) }
        #expect(
            waits == [
                .milliseconds(500), .seconds(1), .seconds(2), .seconds(4), .seconds(8), .seconds(15), .seconds(30), .seconds(60),
                .seconds(60),
                .seconds(60), .seconds(60), .seconds(90), .seconds(90), .seconds(90),
            ])
    }

    @Test func noFailedRoundsWaitsTheShortestTime() {
        #expect(ReconnectSchedule.wait(afterFailedRounds: 0) == .milliseconds(500))
    }
}
