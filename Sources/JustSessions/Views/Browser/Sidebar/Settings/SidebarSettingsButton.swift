import SwiftUI

struct SidebarSettingsButton: View {
    let showsTitle: Bool
    @Environment(\.showAppWideSheet) private var showAppWideSheet

    var body: some View {
        Button {
            showAppWideSheet(.settings)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "gearshape")
                if showsTitle { Text("Settings").fixedSize() }
            }
            .frame(height: InterfaceScale.points(30))
            .contentShape(Rectangle())
        }
        .helpTag("Settings (⌘,)")
        .accessibilityLabel("Settings")
        .accessibilityIdentifier("sidebar.settings")
    }
}
