import Foundation
import Observation

/// Shared by every window. The CLIs are asked only while a window shows Statistics.
@MainActor
@Observable
final class PlanLimitsService {
    struct Status: Equatable {
        var limits: PlanLimits?
        var answeredAt: Date?
        var didNotAnswer = false
    }

    nonisolated static let supportedProviders: [ConversationProvider] = [.claude, .codex, .antigravity]
    private static let askInterval: TimeInterval = 3 * 60

    private(set) var statuses: [ConversationProvider: Status] = [:]
    private(set) var isAsking = false

    @ObservationIgnored private let ask: @Sendable (ConversationProvider) -> PlanLimitsAnswer
    @ObservationIgnored private var lastAsked: Date?

    init(ask: @escaping @Sendable (ConversationProvider) -> PlanLimitsAnswer) {
        self.ask = ask
    }

    func askIfDue(_ providers: [ConversationProvider], now: Date = .now) async {
        if let lastAsked, now.timeIntervalSince(lastAsked) < Self.askInterval { return }
        await askNow(providers, now: now)
    }

    func askNow(_ providers: [ConversationProvider], now: Date = .now) async {
        guard !isAsking else { return }
        isAsking = true
        defer { isAsking = false }
        let ask = ask
        await withTaskGroup(of: (ConversationProvider, PlanLimitsAnswer).self) { group in
            for provider in Self.supportedProviders where providers.contains(provider) {
                group.addTask { (provider, ask(provider)) }
            }
            for await (provider, answer) in group where !Task.isCancelled {
                record(answer, of: provider, at: now)
            }
        }
        if !Task.isCancelled { lastAsked = now }
    }

    private func record(_ answer: PlanLimitsAnswer, of provider: ConversationProvider, at now: Date) {
        switch answer {
        case .limits(let limits): statuses[provider] = Status(limits: limits, answeredAt: now)
        case .noPlanLimits: statuses[provider] = nil
        case .noAnswer: statuses[provider, default: Status()].didNotAnswer = true
        }
    }
}
