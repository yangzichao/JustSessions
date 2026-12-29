import SwiftUI

struct SidebarStatisticsButton: View {
    @Environment(\.showAppWideSheet) private var showAppWideSheet

    var body: some View {
        Button {
            showAppWideSheet(.statistics)
        } label: {
            Image(systemName: "chart.bar")
                .frame(height: InterfaceScale.points(30))
                .contentShape(Rectangle())
        }
        .helpTag("Statistics")
        .accessibilityLabel("Statistics")
        .accessibilityIdentifier("sidebar.statistics")
    }
}
