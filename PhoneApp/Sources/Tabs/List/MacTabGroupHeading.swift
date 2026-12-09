import JustSessionsPhoneProtocol
import SwiftUI

struct MacTabGroupHeading: View {
    let group: PhoneTabGroup
    let isCollapsed: Bool
    let onToggleCollapsed: () -> Void

    var body: some View {
        let color = ThemeColor(role: .tabGroup(group.colorIndex))
        Button(action: onToggleCollapsed) {
            HStack(spacing: 8) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(color)
                    .rotationEffect(.degrees(isCollapsed ? 0 : 90))
                    .frame(width: 14)
                Text(group.projectName)
                    .foregroundStyle(color)
                    .layoutPriority(1)
                if let destination = group.sshDestination {
                    Image(systemName: "server.rack")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ThemePalette.secondaryText)
                    Text(destination)
                        .foregroundStyle(ThemePalette.secondaryText)
                }
                Spacer(minLength: 6)
                if isCollapsed, let status = PhoneTabStatus.mostPressing(of: group.tabs.map(\.status)) {
                    SessionStatusMark(status: status)
                }
                Text(verbatim: "\(group.tabs.count)")
                    .monospacedDigit()
                    .foregroundStyle(ThemePalette.tertiaryText)
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .truncationMode(.middle)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .textCase(nil)
        .accessibilityLabel(Text("\(group.projectName) tab group"))
        .accessibilityValue(isCollapsed ? Text("Collapsed, \(group.tabs.count) tabs") : Text("Expanded, \(group.tabs.count) tabs"))
        .accessibilityAddTraits(.isHeader)
    }
}
