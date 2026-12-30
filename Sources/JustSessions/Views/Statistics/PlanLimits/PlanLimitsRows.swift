import SwiftUI

struct PlanLimitsRows: View {
    let provider: ConversationProvider
    let status: PlanLimitsService.Status

    private var windows: [PlanLimits.Window] { status.limits?.windows ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(windows.enumerated()), id: \.offset) { position, window in
                PlanLimitRow(provider: provider, isFirstOfProvider: position == 0, window: window)
            }
            if status.didNotAnswer {
                HStack(spacing: 6) {
                    PlanLimitProviderLabel(provider: provider, isShown: windows.isEmpty)
                    missingAnswer
                        .foregroundStyle(ThemePalette.secondaryText)
                    Spacer(minLength: 0)
                }
                .font(ThemeFont.detail)
                .padding(.horizontal, StatisticsTableColumns.horizontalPadding)
                .frame(minHeight: InterfaceScale.points(22))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var missingAnswer: Text {
        guard let answeredAt = status.answeredAt else { return Text("\(provider.rawValue) didn't say how much is left") }
        return Text("No new answer. These are from \(answeredAt, format: .dateTime.hour().minute())")
    }
}
