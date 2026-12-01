import SwiftUI

struct ProjectFileRow<MenuItems: View>: View {
    let entry: ProjectFileEntry
    let depth: Int
    let isExpanded: Bool
    let isSelected: Bool
    let isLoading: Bool
    let failure: String?
    let onClick: () -> Void
    var onDoubleClick: () -> Void = {}
    @ViewBuilder let menuItems: () -> MenuItems

    static var height: CGFloat { InterfaceScale.points(24) }
    static var indentationPerDepth: CGFloat { InterfaceScale.points(12) }
    private static var chevronWidth: CGFloat { InterfaceScale.points(14) }

    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 5) {
                chevron
                Image(systemName: ProjectFileIcon.systemImage(for: entry, isExpanded: isExpanded))
                    .font(ThemeFont.glyph(.control))
                    .foregroundStyle(ThemePalette.secondaryText)
                    .frame(width: InterfaceScale.points(16))
                Text(verbatim: entry.name)
                    .font(ThemeFont.callout.weight(isSelected ? .medium : .regular))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 4)
                status
            }
            .padding(.leading, 4 + CGFloat(depth) * Self.indentationPerDepth)
            .padding(.trailing, 8)
            .frame(height: Self.height)
            .contentShape(Rectangle())
            .sidebarRowHighlight(isSelected: isSelected)
        }
        .buttonStyle(ThemePlainButtonStyle(showsHover: false))
        .simultaneousGesture(TapGesture(count: 2).onEnded(onDoubleClick))
        .help(Text(verbatim: failure ?? entry.path))
        .accessibilityLabel(Text(verbatim: entry.name))
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .contextMenu { menuItems() }
    }

    @ViewBuilder
    private var chevron: some View {
        if entry.isFolder {
            Image(systemName: "chevron.right")
                .font(ThemeFont.glyph(.small, weight: .bold))
                .foregroundStyle(ThemePalette.tertiaryText)
                .rotationEffect(.degrees(isExpanded ? 90 : 0))
                .animation(ThemeMotion.disclosure, value: isExpanded)
                .frame(width: Self.chevronWidth)
        } else {
            Color.clear.frame(width: Self.chevronWidth, height: 1)
        }
    }

    @ViewBuilder
    private var status: some View {
        if isLoading {
            ProgressView().controlSize(.mini)
        } else if failure != nil {
            Image(systemName: "exclamationmark.triangle")
                .font(ThemeFont.glyph(.control))
                .foregroundStyle(ThemePalette.warningText)
        }
    }

    private var accessibilityValue: Text {
        guard entry.isFolder else { return Text("File") }
        return isExpanded ? Text("Expanded folder") : Text("Collapsed folder")
    }
}
