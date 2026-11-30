import SwiftUI

struct PermissionRow: View {
    let permission: AppPermission
    let status: AppPermissionStatus?
    let onAskForNotifications: () -> Void

    var body: some View {
        SettingsRow {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(permission.title)
                        .font(ThemeFont.body)
                        .foregroundStyle(ThemePalette.ink)
                    if permission.isOptional {
                        Text("Optional")
                            .font(ThemeFont.detail)
                            .foregroundStyle(ThemePalette.secondaryText)
                    }
                    HelpPopoverButton(title: permission.title, explanation: permission.explanation)
                        .accessibilityIdentifier("settings.help.permission.\(permission.id)")
                        .padding(.vertical, -4)
                }
                if let status {
                    AppPermissionStatusLabel(status: status, isOptional: permission.isOptional)
                }
            }
        } control: {
            HStack(spacing: 8) {
                if permission == .notifications, status == .notAskedYet {
                    Button("Ask Now", action: onAskForNotifications)
                }
                Button("Open System Settings") { permission.openSystemSettings() }
            }
            .buttonStyle(QuietBorderedButtonStyle())
            .controlSize(.small)
        }
        .accessibilityElement(children: .contain)
    }
}
