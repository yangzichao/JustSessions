import SwiftUI

struct JumpPaletteRow: View {
    let item: JumpPaletteItem
    let isHighlighted: Bool
    let onChoose: () -> Void

    @State private var isHovered = false

    private var place: String {
        [item.projectName, item.hostName].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        Button(action: onChoose) {
            HStack(spacing: 8) {
                icon
                    .font(ThemeFont.glyph(.control, weight: .medium))
                    .frame(width: InterfaceScale.points(14))
                    .accessibilityHidden(true)
                Text(verbatim: item.title)
                    .font(ThemeFont.body)
                    .truncationMode(.tail)
                    .layoutPriority(1)
                Text(verbatim: place)
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .truncationMode(.middle)
                    .frame(minWidth: place.isEmpty ? 0 : InterfaceScale.points(60), alignment: .leading)
                Spacer(minLength: 0)
                if let lastActivity = item.lastActivity { SessionAgeLabel(lastActivity: lastActivity) }
                if let status = item.status { SessionStatusIndicator(status: status) }
            }
            .lineLimit(1)
            .padding(.horizontal, 8)
            .frame(height: JumpPaletteMetrics.rowHeight)
            .background {
                if isHighlighted {
                    RoundedRectangle(.control).fill(ThemePalette.pressedFill)
                } else if isHovered {
                    RoundedRectangle(.control).fill(ThemePalette.hoverFill)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(ThemePressButtonStyle())
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isHighlighted ? .isSelected : [])
    }

    @ViewBuilder private var icon: some View {
        if let provider = item.provider {
            provider.iconImage(size: InterfaceScale.points(12))
                .foregroundStyle(provider.tintColor)
        } else {
            Image(systemName: isProject ? "folder" : "terminal")
                .foregroundStyle(ThemePalette.secondaryText)
        }
    }

    private var isProject: Bool {
        if case .project = item.target { return true }
        return false
    }
}
