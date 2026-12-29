import Foundation
import Testing

@testable import JustSessions

struct UsageSummaryBuilderTests {
    private static let today = UsageDay(number: 20_800)

    private func session(
        _ id: String, provider: ConversationProvider = .claude, parentID: String? = nil, projectPath: String? = "/tmp/project"
    ) -> UsageSession {
        UsageSession(provider: provider, host: .thisMac, conversationID: id, parentConversationID: parentID, projectPath: projectPath)
    }

    private func total(
        _ session: Int64, daysAgo: Int64 = 0, model: String = "claude-opus-5-6", output: Int64 = 0, cost: Double? = nil, credits: Double = 0
    ) -> DailyUsageTotal {
        DailyUsageTotal(
            day: Self.today.advanced(by: -daysAgo), session: session, modelID: model,
            conditions: UsagePricingConditions(promptSize: .upTo100K, costIsRecorded: cost != nil),
            sums: UsageSums(
                responseCount: 1, tokens: TokenCounts(output: output), webSearchCount: 0, recordedCostInUSD: cost ?? 0, credits: credits))
    }

    private func summary(
        _ sessions: [Int64: UsageSession], _ totals: [DailyUsageTotal], period: UsagePeriod = .last30Days, measure: UsageMeasure = .cost
    ) -> UsageSummary {
        UsageSummaryBuilder(sessions: sessions, period: period, measure: measure, today: Self.today).summary(of: totals)
    }

    @Test func costComesFromThePriceListUnlessTheCLISavedIt() throws {
        let price = try #require(ModelPriceList.bundled.price(ofModelNamed: "claude-opus-5-6"))

        let summary = summary(
            [1: session("a"), 2: session("b", provider: .pi)], [total(1, output: 1_000_000), total(2, output: 1_000_000, cost: 0.5)])

        #expect(summary.total.costInUSD == price.output + 0.5)
        #expect(summary.rows[.provider]?.map(\.subject) == [.provider(.claude), .provider(.pi)])
    }

    @Test func tokensOfAModelWithoutAPriceAreReportedApart() {
        let summary = summary([1: session("a")], [total(1, model: "my-local-model", output: 70)])

        #expect(summary.total.costInUSD == 0)
        #expect(summary.total.unpricedTokenCount == 70)
        #expect(summary.unpricedModels == ["my-local-model"])
    }

    @Test func aSubagentsUsageIsItsSessions() {
        let summary = summary(
            [1: session("a"), 2: session("sub", parentID: "a", projectPath: "/tmp/other"), 3: session("nested", parentID: "sub")],
            [total(1, output: 1), total(2, output: 2), total(3, output: 4)], measure: .tokens)

        #expect(summary.sessionCount == 1)
        #expect(summary.rows[.session]?.map(\.amounts.tokens.output) == [7])
        #expect(summary.rows[.project]?.map(\.subject) == [.project(ProjectLocation(host: .thisMac, path: "/tmp/project"))])
    }

    @Test func aSubagentOfASessionThatUsedNothingItselfIsStillThatSessions() {
        let summary = summary([2: session("sub", parentID: "a")], [total(2, output: 2)])

        #expect(
            summary.rows[.session]?.map(\.subject) == [
                .session(conversationID: "a", provider: .claude, project: ProjectLocation(host: .thisMac, path: "/tmp/project"))
            ])
    }

    @Test func rowsAreInOrderOfTheChosenMeasure() {
        let sessions: [Int64: UsageSession] = [1: session("cheap"), 2: session("costly", provider: .pi)]
        let totals = [total(1, model: "my-local-model", output: 900), total(2, output: 5, cost: 3)]

        #expect(summary(sessions, totals).rows[.provider]?.first?.subject == .provider(.pi))
        #expect(summary(sessions, totals, measure: .tokens).rows[.provider]?.first?.subject == .provider(.claude))
    }

    @Test func creditsOfCodexAndKiroAreKeptApart() {
        let summary = summary(
            [1: session("a", provider: .codex), 2: session("b", provider: .kiro)],
            [total(1, model: "gpt-6.2-sol", output: 1_000_000), total(2, model: "", credits: 1.5)])

        #expect(summary.total.codexCredits > 0)
        #expect(summary.total.kiroCredits == 1.5)
        #expect(summary.unpricedModels.isEmpty)
    }

    @Test(arguments: [
        (UsagePeriod.today, Int64(20_800)), (.last7Days, 20_794), (.last30Days, 20_771), (.last90Days, 20_711),
    ])
    func aPeriodEndsToday(period: UsagePeriod, firstDay: Int64) {
        #expect(period.firstDay(endingOn: Self.today)?.number == firstDay)
        #expect(summary([:], [], period: period).firstDay.number == firstDay)
    }

    @Test func longSpansAreShownByWeekOrMonth() {
        #expect(summary([1: session("a")], [total(1, daysAgo: 60)], period: .allTime).interval == .day)
        #expect(summary([1: session("a")], [total(1, daysAgo: 200)], period: .allTime).interval == .week)
        #expect(summary([1: session("a")], [total(1, daysAgo: 900)], period: .allTime).interval == .month)
    }

    @Test func weeksStartOnMondayAndMonthsOnTheirFirstDay() {
        let calendar = Calendar.gmt
        for day in stride(from: Int64(-20), through: 20_820, by: 13) {
            let week = UsageChartInterval.week.start(of: UsageDay(number: day))
            #expect(calendar.component(.weekday, from: week.midnightInGMT) == 2)
            #expect((0..<7).contains(day - week.number))
            let month = UsageChartInterval.month.start(of: UsageDay(number: day))
            #expect(calendar.component(.day, from: month.midnightInGMT) == 1)
            #expect(calendar.isDate(month.midnightInGMT, equalTo: UsageDay(number: day).midnightInGMT, toGranularity: .month))
        }
        #expect(UsageChartInterval.month.next(after: UsageDay(number: 0)).number == 31)
        #expect(UsageChartInterval.week.next(after: UsageDay(number: 4)).number == 11)
    }
}
