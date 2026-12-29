import Testing

@testable import JustSessions

struct UsageChartColumnsTests {
    private let firstDay = UsageDay(number: 20_000)
    private let secondDay = UsageDay(number: 20_001)

    @Test func providersStackInOneOrderWithoutTheOnesAtZero() throws {
        let columns = UsageChartColumns(
            summary: summary([
                (secondDay, .claude, 2), (firstDay, .claude, 3), (firstDay, .codex, 5), (firstDay, .pi, 0),
            ]), measure: .cost)

        #expect(columns.providers == [.codex, .claude])
        #expect(columns.segments.map(\.provider) == [.codex, .claude, .claude])
        #expect(columns.segments.map(\.start) == [0, 5, 0])
        #expect(columns.segments.map(\.end) == [5, 8, 2])
        #expect(columns.segments.map(\.isTop) == [false, true, true])
        #expect(columns.highestTotal == 8)
    }

    @Test func aProvidersValueIsThePeriodsUntilADayIsPointedAt() {
        let columns = UsageChartColumns(
            summary: summary([(firstDay, .claude, 3), (secondDay, .claude, 2), (firstDay, .codex, 5)]), measure: .cost)

        #expect(columns.value(of: .claude, in: nil) == 5)
        #expect(columns.value(of: .claude, in: secondDay) == 2)
        #expect(columns.value(of: .codex, in: secondDay) == 0)
    }

    private func summary(_ bars: [(UsageDay, ConversationProvider, Double)]) -> UsageSummary {
        UsageSummary(
            firstDay: firstDay, lastDay: secondDay,
            bars: bars.map { day, provider, cost in
                UsageSummary.Bar(intervalStart: day, provider: provider, amounts: UsageAmounts(costInUSD: cost))
            })
    }
}
