import SwiftUI

struct FilesPanelHeader<Tabs: View, Accessory: View>: View {
    let browser: ProjectFileBrowser
    var refreshLabel: LocalizedStringKey = "Refresh files"
    var onRefresh: (() -> Void)?
    @ViewBuilder let tabs: () -> Tabs
    @ViewBuilder let accessory: () -> Accessory

    var body: some View {
        HStack(spacing: 6) {
            if browser.project != nil {
                tabs()
                Button {
                    if let onRefresh { onRefresh() } else { browser.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(22))
                        .contentShape(Rectangle())
                }
                .buttonStyle(ThemePlainButtonStyle())
                .foregroundStyle(ThemePalette.secondaryText)
                .disabled(browser.isHostDisconnected)
                .helpTag(refreshLabel)
                .accessibilityLabel(refreshLabel)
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
        .padding(.trailing, 6)
        .frame(height: InterfaceScale.points(32))
        .background {
            Rectangle()
                .fill(ThemePalette.sidebarSurface)
                .filesPanelDocking()
        }
        .overlay(alignment: .bottom) { ThemeDivider() }
    }
}
