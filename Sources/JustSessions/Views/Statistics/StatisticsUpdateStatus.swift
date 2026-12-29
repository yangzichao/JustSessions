import SwiftUI

struct StatisticsUpdateStatus: View {
    let statistics: UsageStatisticsService

    var body: some View {
        Group {
            if let progress = statistics.progress {
                HStack(spacing: 6) {
                    ProgressView()
                        .controlSize(.mini)
                    Text("Counting… \(progress.readCount) of \(progress.totalCount)")
                        .monospacedDigit()
                }
                .foregroundStyle(ThemePalette.secondaryText)
                .accessibilityElement(children: .combine)
            } else if let failure = statistics.failure {
                Text(verbatim: failure)
                    .foregroundStyle(ThemePalette.errorText)
                    .textSelection(.enabled)
            }
        }
        .font(ThemeFont.detail)
        .lineLimit(2)
    }
}
