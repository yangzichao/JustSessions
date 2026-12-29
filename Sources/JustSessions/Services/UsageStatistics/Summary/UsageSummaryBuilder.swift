struct UsageSummaryBuilder {
    private struct PricedModel {
        let name: String
        let price: ModelPrice?
        let position: Int
    }

    private struct SessionPositions {
        let provider: Int
        let host: Int
        let project: Int
        let startedSession: Int
    }

    private struct BarKey: Hashable {
        let intervalStart: UsageDay
        let provider: ConversationProvider
    }

    let sessions: [Int64: UsageSession]
    let period: UsagePeriod
    let measure: UsageMeasure
    let today: UsageDay
    var prices = ModelPriceList.bundled

    func summary(of totals: [DailyUsageTotal]) -> UsageSummary {
        let firstDay = period.firstDay(endingOn: today) ?? totals.lazy.map(\.day).min() ?? today
        let interval = UsageChartInterval.fitting(from: firstDay, through: today)
        let ancestry = UsageSessionAncestry(sessions: sessions)
        var total = UsageAmounts()
        var models: [String: PricedModel] = [:]
        var positionsBySession: [Int64: SessionPositions] = [:]
        var intervalStarts: [UsageDay: UsageDay] = [:]
        var bars: [BarKey: UsageAmounts] = [:]
        var providers = UsageAmountsBySubject()
        var modelNames = UsageAmountsBySubject()
        var hosts = UsageAmountsBySubject()
        var projects = UsageAmountsBySubject()
        var startedSessions = UsageAmountsBySubject()
        var unpriced: [String: Int64] = [:]

        for daily in totals {
            guard let session = sessions[daily.session] else { continue }
            let positions: SessionPositions
            if let known = positionsBySession[daily.session] {
                positions = known
            } else {
                let started = ancestry.startedSession(of: session)
                positions = SessionPositions(
                    provider: providers.position(of: .provider(session.provider)),
                    host: hosts.position(of: .host(session.host)),
                    project: projects.position(of: started.project.map(UsageSubject.project) ?? .unknownProject),
                    startedSession: startedSessions.position(
                        of: .session(conversationID: started.conversationID, provider: started.provider, project: started.project)))
                positionsBySession[daily.session] = positions
            }
            let model: PricedModel
            if let known = models[daily.modelID] {
                model = known
            } else {
                let name = UsageModelName.canonical(daily.modelID)
                model = PricedModel(
                    name: name, price: prices.price(ofModelNamed: name), position: modelNames.position(of: .model(name)))
                models[daily.modelID] = model
            }
            let intervalStart = intervalStarts[daily.day] ?? interval.start(of: daily.day)
            intervalStarts[daily.day] = intervalStart

            let added = Self.amounts(of: daily, model: model, provider: session.provider)
            if added.unpricedTokenCount > 0 { unpriced[model.name, default: 0] += added.unpricedTokenCount }
            total += added
            bars[BarKey(intervalStart: intervalStart, provider: session.provider), default: UsageAmounts()] += added
            providers.add(added, at: positions.provider)
            modelNames.add(added, at: model.position)
            hosts.add(added, at: positions.host)
            projects.add(added, at: positions.project)
            startedSessions.add(added, at: positions.startedSession)
        }

        return UsageSummary(
            total: total,
            sessionCount: startedSessions.rows.count,
            firstDay: firstDay,
            lastDay: today,
            interval: interval,
            bars: bars.map { UsageSummary.Bar(intervalStart: $0.key.intervalStart, provider: $0.key.provider, amounts: $0.value) }
                .sorted { ($0.intervalStart, $0.provider.rawValue) < ($1.intervalStart, $1.provider.rawValue) },
            rows: [
                .provider: sorted(providers.rows), .model: sorted(modelNames.rows), .host: sorted(hosts.rows),
                .project: sorted(projects.rows), .session: sorted(startedSessions.rows),
            ],
            unpricedModels: unpriced.sorted { ($1.value, $0.key) < ($0.value, $1.key) }.map(\.key))
    }

    private func sorted(_ rows: [UsageBreakdownRow]) -> [UsageBreakdownRow] {
        rows.sorted { left, right in
            let values = (left.amounts.value(of: measure), right.amounts.value(of: measure))
            if values.0 != values.1 { return values.0 > values.1 }
            if left.amounts.tokens.total != right.amounts.tokens.total { return left.amounts.tokens.total > right.amounts.tokens.total }
            return left.subject.nameInOrderOfEquals < right.subject.nameInOrderOfEquals
        }
    }

    private static func amounts(of daily: DailyUsageTotal, model: PricedModel, provider: ConversationProvider) -> UsageAmounts {
        let sums = daily.sums
        var amounts = UsageAmounts(responseCount: sums.responseCount, tokens: sums.tokens)
        if daily.conditions.costIsRecorded {
            amounts.costInUSD = sums.recordedCostInUSD
        } else if let price = model.price {
            amounts.costInUSD = price.cost(of: sums.tokens, webSearchCount: sums.webSearchCount, under: daily.conditions)
        } else {
            amounts.unpricedTokenCount = sums.tokens.total
        }
        switch provider {
        case .codex:
            amounts.codexCredits =
                CodexCreditRates.credits(
                    for: sums.tokens, modelName: model.name, price: model.price, speed: daily.conditions.speed) ?? 0
        case .kiro: amounts.kiroCredits = sums.credits
        case .claude, .antigravity, .opencode, .pi: break
        }
        return amounts
    }
}
