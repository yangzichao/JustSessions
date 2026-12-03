import SwiftUI

struct SidebarOtherProjectsRow: View {
    let projectCount: Int
    let isExpanded: Bool
    let isDropTarget: Bool
    let onToggle: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 0) {
                Image(systemName: "chevron.right")
                    .font(ThemeFont.glyph(.small, weight: .bold))
                    .foregroundStyle(ThemePalette.tertiaryText)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    .animation(ThemeMotion.disclosure, value: isExpanded)
                    .frame(width: SidebarProjectRow.chevronWidth)
                HStack(spacing: 7) {
                    Image(systemName: "tray")
                        .font(ThemeFont.callout)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .frame(width: InterfaceScale.points(16))
                    Text("Other projects")
                        .font(ThemeFont.callout.weight(.medium))
                        .foregroundStyle(ThemePalette.secondaryText)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(projectCount.formatted())
                        .font(ThemeFont.detail.monospacedDigit())
                        .foregroundStyle(ThemePalette.secondaryText)
                }
                .padding(.trailing, 8)
            }
            .frame(height: SidebarProjectRow.height(withParentLabel: false))
            .contentShape(Rectangle())
        }
        .buttonStyle(ThemePlainButtonStyle(showsHover: false))
        .background(SidebarRowBackground(isSelected: isDropTarget, isHovered: isHovered))
        .onHover { isHovered = $0 }
        .help("Projects you haven't used in JustSessions. Drag one above this row, or open it in a tab, to move it up.")
        .accessibilityLabel("Other projects, \(projectCount)")
        .accessibilityValue(isExpanded ? Text("Expanded") : Text("Collapsed"))
    }
}
