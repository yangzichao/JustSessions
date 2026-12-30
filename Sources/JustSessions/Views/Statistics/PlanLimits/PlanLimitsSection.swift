import SwiftUI

struct PlanLimitsSection: View {
    private static let dueCheckInterval: Duration = .seconds(10)

    let planLimits: PlanLimitsService
    let providers: [ConversationProvider]
    @State private var refresh: Task<Void, Never>?

    private var shownProviders: [ConversationProvider] {
        PlanLimitsService.supportedProviders.filter { providers.contains($0) && planLimits.statuses[$0] != nil }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !shownProviders.isEmpty {
                PlanLimitsHeader(isAsking: planLimits.isAsking) {
                    refresh = Task { await planLimits.askNow(providers) }
                }
                VStack(spacing: 0) {
                    ForEach(shownProviders) { provider in
                        if let status = planLimits.statuses[provider] { PlanLimitsRows(provider: provider, status: status) }
                    }
                }
                .padding(.vertical, 4)
                .background(ThemePalette.raisedSurface, in: RoundedRectangle(.card))
                .overlay(RoundedRectangle(.card).stroke(ThemePalette.hairline, lineWidth: 1))
            }
        }
        .task(id: providers) {
            while !Task.isCancelled {
                await planLimits.askIfDue(providers)
                try? await Task.sleep(for: Self.dueCheckInterval)
            }
        }
        .onDisappear { refresh?.cancel() }
    }
}
