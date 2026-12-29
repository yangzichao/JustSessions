import Testing

@testable import JustSessions

struct UsageChartLabelsTests {
    private let lastDay = UsageDay(number: 20_800)

    @Test(arguments: [2, 7, 30, 90, 210, 700, 4_000])
    func labelsNameBarsAtEqualDistancesAndLeaveRoomForTheLastOne(dayCount: Int64) throws {
        let summary = UsageSummary(firstDay: lastDay.advanced(by: 1 - dayCount), lastDay: lastDay)

        let labelled = UsageChartLabels(summary: summary).labelledIntervals

        #expect((2...7).contains(labelled.count))
        #expect(labelled.first == summary.interval.start(of: summary.firstDay))
        #expect(labelled.allSatisfy { summary.interval.start(of: $0) == $0 })
        let shareAfterLastLabel = Double(lastDay.number - labelled[labelled.count - 1].number + 1) / Double(dayCount)
        #expect(shareAfterLastLabel > 0.04)
    }

    @Test func oneDayHasOneLabel() {
        #expect(UsageChartLabels(summary: UsageSummary(firstDay: lastDay, lastDay: lastDay)).labelledIntervals == [lastDay])
    }
}
