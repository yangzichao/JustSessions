import SwiftUI

@MainActor
enum SettingsSidebarMetrics {
    static var width: CGFloat { InterfaceScale.points(184) }
}

struct SettingsSidebar: View {
    @Binding var selectedTab: SettingsTab

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(SettingsTab.sidebarGroups.enumerated()), id: \.offset) { _, group in
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(group) { tab in
                            SettingsSidebarRow(
                                tab: tab,
                                isSelected: selectedTab.sidebarTab == tab,
                                onSelect: { selectedTab = tab }
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 14)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: SettingsSidebarMetrics.width)
        .frame(maxHeight: .infinity)
        .background(ThemePalette.sidebarSurface)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(ThemePalette.hairline)
                .frame(width: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Settings")
    }
}
