import JustSessionsPhoneProtocol
import SwiftUI

struct SessionTabHeader: View {
    static let swipeDistance: CGFloat = 44

    let sessionID: String
    let session: PhoneSessionSummary?
    let hasEnded: Bool
    let tabList: MacTabList
    let onSwitch: (String) -> Void
    @GestureState private var dragWidth: CGFloat = 0

    var body: some View {
        let previousSessionID = tabList.sessionID(before: sessionID)
        let nextSessionID = tabList.sessionID(after: sessionID)
        let placement = tabList.tab(showing: sessionID)
        HStack(spacing: 6) {
            switchButton(systemImage: "chevron.left", label: "Previous session", target: previousSessionID)
            MacTabIcon(toolName: placement?.tab.toolName ?? session?.toolName)
            VStack(alignment: .leading, spacing: 1) {
                projectLine(group: placement?.group)
                Text(placement?.tab.title ?? session?.title ?? "")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ThemePalette.ink)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .offset(x: dragWidth / 4)
            if let status = shownStatus(placement?.tab.status) {
                SessionStatusMark(status: status)
            }
            if let position = tabList.position(of: sessionID) {
                Text("\(position) of \(tabList.switchingOrder.count)")
                    .font(.caption.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(ThemePalette.tertiaryText)
            }
            switchButton(systemImage: "chevron.right", label: "Next session", target: nextSessionID)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity)
        .background(ThemePalette.sidebarSurface)
        .overlay(alignment: .bottom) { Rectangle().fill(ThemePalette.hairline).frame(height: 1) }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 12)
                .updating($dragWidth) { value, dragWidth, _ in dragWidth = value.translation.width }
                .onEnded { value in
                    if value.translation.width <= -Self.swipeDistance, let nextSessionID {
                        onSwitch(nextSessionID)
                    } else if value.translation.width >= Self.swipeDistance, let previousSessionID {
                        onSwitch(previousSessionID)
                    }
                }
        )
        .animation(.snappy, value: dragWidth)
        .accessibilityElement(children: .combine)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if let nextSessionID { onSwitch(nextSessionID) }
            case .decrement: if let previousSessionID { onSwitch(previousSessionID) }
            @unknown default: break
            }
        }
        .accessibilityIdentifier("session.tabHeader")
    }

    private func shownStatus(_ tabStatus: PhoneTabStatus?) -> PhoneTabStatus? {
        if hasEnded { return .ended }
        return tabStatus ?? session.map { PhoneTabStatus($0.status) }
    }

    @ViewBuilder
    private func projectLine(group: PhoneTabGroup?) -> some View {
        HStack(spacing: 4) {
            if let group {
                Text(group.projectName)
                    .foregroundStyle(ThemeColor(role: .tabGroup(group.colorIndex)))
                if let destination = group.sshDestination {
                    Image(systemName: "server.rack")
                    Text(destination)
                }
            } else if let session {
                Text("\(session.projectName) · Not in a tab")
            }
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(ThemePalette.secondaryText)
        .lineLimit(1)
    }

    private func switchButton(systemImage: String, label: LocalizedStringKey, target: String?) -> some View {
        Button {
            if let target { onSwitch(target) }
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 32, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(target == nil ? ThemePalette.tertiaryText.opacity(0.5) : ThemePalette.secondaryText)
        .disabled(target == nil)
        .accessibilityLabel(label)
    }
}
