import SwiftUI

struct ProjectChangeRow<MenuItems: View>: View {
    let change: ProjectChange
    let isSelected: Bool
    let onClick: () -> Void
    @ViewBuilder let menuItems: () -> MenuItems

    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 6) {
                ProjectChangeKindBadge(kind: change.kind)
                Text(verbatim: change.name)
                    .font(ThemeFont.callout.weight(isSelected ? .medium : .regular))
                    .strikethrough(change.kind == .deleted)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .layoutPriority(1)
                if let folder = change.folder {
                    Text(verbatim: folder)
                        .font(ThemeFont.detail)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .lineLimit(1)
                        .truncationMode(.head)
                }
                Spacer(minLength: 4)
                if let lineCounts = change.lineCounts {
                    ProjectChangeLineCountsLabel(added: lineCounts.added, removed: lineCounts.removed)
                }
            }
            .padding(.horizontal, 6)
            .frame(height: InterfaceScale.points(24))
            .contentShape(Rectangle())
            .sidebarRowHighlight(isSelected: isSelected)
        }
        .buttonStyle(ThemePlainButtonStyle(showsHover: false))
        .help(Text(verbatim: change.path))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: change.path))
        .accessibilityValue(ProjectChangeKindBadge.description(of: change.kind))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("changes.row")
        .contextMenu { menuItems() }
    }
}
