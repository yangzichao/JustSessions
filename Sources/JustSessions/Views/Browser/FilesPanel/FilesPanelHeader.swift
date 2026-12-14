import SwiftUI

struct FilesPanelHeader<Tabs: View, Accessory: View>: View {
    let browser: ProjectFileBrowser
    let refreshLabel: LocalizedStringKey
    let onRefresh: () -> Void
    @ViewBuilder let tabs: () -> Tabs
    @ViewBuilder let accessory: () -> Accessory

    var body: some View {
        HStack(spacing: 0) {
            if browser.project != nil {
                tabs()
                FilesPanelHeaderIconButton(systemImage: "arrow.clockwise", label: refreshLabel, action: onRefresh)
                    .disabled(browser.isHostDisconnected)
                    .accessibilityIdentifier("filesPanel.refresh")
            } else {
                Text("Files")
                    .font(ThemeFont.callout.weight(.semibold))
                    .foregroundStyle(ThemePalette.secondaryText)
                    .padding(.leading, 12)
                    .allowsHitTesting(false)
                Spacer(minLength: 4)
            }
            accessory()
        }
        .padding(.trailing, FilesPanelHeaderIconMetrics.trailingInsetBelowTitleBarButton)
        .frame(height: InterfaceScale.points(32))
        .background {
            Rectangle()
                .fill(ThemePalette.sidebarSurface)
                .filesPanelDocking()
        }
        .overlay(alignment: .bottom) { ThemeDivider() }
    }
}
