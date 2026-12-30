import SwiftUI

struct StatisticsSheet: View {
    private static let contentHeight: CGFloat = 560

    private struct SummaryRequest: Equatable {
        let period: UsagePeriod
        let measure: UsageMeasure
        let ledgerRevision: Int
    }

    let store: ConversationStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("statisticsPeriod") private var period = UsagePeriod.last30Days
    @AppStorage("statisticsMeasure") private var measure = UsageMeasure.cost
    @AppStorage("statisticsBreakdown") private var breakdown = UsageBreakdown.provider
    @State private var userID = UUID()
    @State private var summary: UsageSummary?

    private var statistics: UsageStatisticsService { store.usageStatistics }
    private var planLimits: PlanLimitsService { store.planLimits }

    var body: some View {
        ThemeSheetLayout(title: Text("Statistics"), width: ThemeSheetMetrics.wideWidth) {
            StatisticsHelpButton()
        } content: {
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: ThemeSheetMetrics.sectionSpacing) {
                    PlanLimitsSection(planLimits: planLimits, providers: store.newSessionProviders(on: .thisMac))
                    StatisticsPeriodPicker(period: $period)
                    if let summary, summary.total.responseCount > 0 {
                        StatisticsTotalsView(summary: summary)
                        if period != .today { StatisticsChartSection(summary: summary, measure: $measure) }
                        StatisticsBreakdownSection(summary: summary, store: store, measure: measure, breakdown: $breakdown)
                    } else {
                        StatisticsEmptyMessage(
                            isCounting: summary == nil || !statistics.hasFinishedAnUpdate, failure: statistics.failure)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .contentMargins(.horizontal, ThemeSheetMetrics.margin, for: .scrollContent)
            .padding(.horizontal, -ThemeSheetMetrics.margin)
            .frame(height: InterfaceScale.points(Self.contentHeight))
        } footer: {
            StatisticsUpdateStatus(statistics: statistics)
            Spacer()
            Button("Done") { dismiss() }
                .buttonStyle(ThemeProminentButtonStyle())
                .keyboardShortcut(.defaultAction)
        }
        .foregroundStyle(ThemePalette.ink)
        .background(AppWideSheetTerminationPolicy())
        .appLanguage(from: .shared)
        .onAppear {
            statistics.beginUse(by: userID)
            store.countUsage()
        }
        .onDisappear { statistics.endUse(by: userID) }
        .onChange(of: store.conversationsRevision) { store.countUsage() }
        .task(id: SummaryRequest(period: period, measure: measure, ledgerRevision: statistics.ledgerRevision)) {
            guard let summary = await statistics.summary(of: period, by: measure), !Task.isCancelled else { return }
            self.summary = summary
        }
    }
}
