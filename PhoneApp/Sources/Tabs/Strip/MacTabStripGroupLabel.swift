import JustSessionsPhoneProtocol
import SwiftUI

struct MacTabStripGroupLabel: View {
    let group: PhoneTabGroup
    let color: ThemeColor
    let isCollapsed: Bool
    let onToggleCollapsed: () -> Void

    var body: some View {
        Button(action: onToggleCollapsed) {
            HStack(spacing: 5) {
                if group.sshDestination != nil {
                    Image(systemName: "server.rack")
                        .font(.system(size: 11, weight: .semibold))
                }
                Text(group.projectName)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: 140)
                if isCollapsed {
                    Text(verbatim: "\(group.tabs.count)")
                        .monospacedDigit()
                    if let status = PhoneTabStatus.mostPressing(of: group.tabs.map(\.status)) {
                        SessionStatusMark(status: status)
                    }
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .frame(height: 28)
            .background(RoundedRectangle(.control).fill(color.opacity(0.15)))
            .padding(.bottom, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("\(group.projectName) tab group"))
        .accessibilityValue(isCollapsed ? Text("Collapsed, \(group.tabs.count) tabs") : Text("Expanded, \(group.tabs.count) tabs"))
    }
}
