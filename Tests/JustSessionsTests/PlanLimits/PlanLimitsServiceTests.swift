import Foundation
import Testing

@testable import JustSessions

@MainActor
struct PlanLimitsServiceTests {
    private let answers = LockedValue<[ConversationProvider: PlanLimitsAnswer]>([:])
    private let asked = LockedValue<[ConversationProvider]>([])
    private let service: PlanLimitsService
    private let limits = PlanLimits(windows: [.init(length: .week, scope: nil, usedFraction: 0.5, resetsAt: nil)])
    private let start = Date(timeIntervalSince1970: 1_798_000_000)

    init() {
        service = PlanLimitsService(ask: { [answers, asked] provider in
            asked.update { $0.append(provider) }
            return answers.value[provider] ?? .noPlanLimits
        })
    }

    @Test func asksOnlyTheOfferedCLIsThatCanTell() async {
        await service.askNow([.kiro, .codex, .pi], now: start)

        #expect(asked.value == [.codex])
        #expect(service.statuses.isEmpty)
    }

    @Test func asksAgainOnlyAfterAWhile() async {
        await service.askIfDue([.codex], now: start)
        await service.askIfDue([.codex], now: start.addingTimeInterval(60))
        #expect(asked.value.count == 1)

        await service.askIfDue([.codex], now: start.addingTimeInterval(200))
        #expect(asked.value.count == 2)
    }

    @Test func keepsTheLastLimitsWhenACLIStopsAnswering() async {
        answers.update { $0[.claude] = .limits(limits) }
        await service.askNow([.claude], now: start)
        answers.update { $0[.claude] = .noAnswer }
        await service.askNow([.claude], now: start.addingTimeInterval(60))

        #expect(service.statuses[.claude] == .init(limits: limits, answeredAt: start, didNotAnswer: true))

        answers.update { $0[.claude] = .noPlanLimits }
        await service.askNow([.claude], now: start.addingTimeInterval(120))
        #expect(service.statuses[.claude] == nil)
    }

    @Test func anAnswerCutShortByClosingStatisticsIsNotRecorded() async {
        answers.update { $0[.claude] = .noAnswer }
        let asking = Task { await service.askNow([.claude], now: start) }
        asking.cancel()
        await asking.value

        #expect(service.statuses.isEmpty)
        asked.update { $0.removeAll() }
        await service.askIfDue([.claude], now: start)
        #expect(asked.value == [.claude])
    }
}
