import SwiftUI

struct SettingsSidebarRow: View {
    let tab: SettingsTab
    let isSelected: Bool
    let onSelect: () -> Void

    @State private var isHovered = false

    private var background: AnyShapeStyle {
        if isSelected { return AnyShapeStyle(ThemeColor(role: .selectedRow(nil))) }
        return isHovered ? AnyShapeStyle(ThemePalette.hoverFill) : AnyShapeStyle(Color.clear)
    }

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 8) {
                Image(systemName: tab.symbolName)
                    .font(ThemeFont.body)
                    .foregroundStyle(isSelected ? ThemePalette.ink : ThemePalette.secondaryText)
                    .frame(width: InterfaceScale.points(18))
                Text(tab.title)
                    .font(ThemeFont.body.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(ThemePalette.ink)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .frame(height: InterfaceScale.points(28))
            .background(background, in: RoundedRectangle(.control))
            .contentShape(RoundedRectangle(.control))
        }
        .buttonStyle(ThemePressButtonStyle())
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("settings.sidebar.\(tab.rawValue)")
    }
}
