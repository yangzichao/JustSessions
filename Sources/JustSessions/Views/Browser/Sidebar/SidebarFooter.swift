import SwiftUI

struct SidebarFooter: View {
    let onAddRemoteHost: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            buttons(showSettingsTitle: true)
            buttons(showSettingsTitle: false)
        }
        .buttonStyle(ThemePlainButtonStyle(horizontalPadding: 6))
        .foregroundStyle(ThemePalette.ink)
        .font(ThemeFont.callout)
        .padding(.leading, 10)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
    }

    private func buttons(showSettingsTitle: Bool) -> some View {
        HStack(spacing: 4) {
            SidebarAddRemoteHostButton(action: onAddRemoteHost)
                .onboardingTourStop(.sshHosts)
            Spacer(minLength: 0)
            SidebarStatisticsButton()
            SidebarSettingsButton(showsTitle: showSettingsTitle)
        }
    }
}
