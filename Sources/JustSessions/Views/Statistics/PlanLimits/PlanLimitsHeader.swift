import SwiftUI

struct PlanLimitsHeader: View {
    let isAsking: Bool
    let onRefresh: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text("Plan limits")
                .font(ThemeFont.heading)
            Group {
                if isAsking {
                    ProgressView()
                        .controlSize(.mini)
                        .accessibilityLabel("Checking plan limits")
                } else {
                    Button(action: onRefresh) {
                        Image(systemName: "arrow.clockwise")
                            .font(ThemeFont.glyph(.control, weight: .medium))
                            .foregroundStyle(ThemePalette.secondaryText)
                            .frame(width: InterfaceScale.points(20), height: InterfaceScale.points(20))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(ThemePlainButtonStyle(cornerRadius: .small))
                    .help("Check plan limits again")
                    .accessibilityLabel("Check plan limits again")
                    .accessibilityIdentifier("statistics.planLimits.refresh")
                }
            }
            .frame(width: InterfaceScale.points(20), height: InterfaceScale.points(20))
        }
    }
}
