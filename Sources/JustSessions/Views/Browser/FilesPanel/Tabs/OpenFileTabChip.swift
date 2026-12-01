import SwiftUI

struct OpenFileTabChip<MenuItems: View>: View {
    let tab: OpenProjectFileTab
    let isSelected: Bool
    let onSelect: () -> Void
    let onKeepOpen: () -> Void
    let onClose: () -> Void
    @ViewBuilder let menuItems: () -> MenuItems

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 2) {
            Button(action: onSelect) {
                HStack(spacing: 4) {
                    Image(systemName: ProjectFileIcon.systemImage(forFileNamed: tab.file.name))
                        .font(ThemeFont.glyph(.control))
                        .foregroundStyle(ThemePalette.secondaryText)
                    Text(verbatim: tab.file.name)
                        .font(ThemeFont.callout.weight(isSelected ? .medium : .regular))
                        .italic(tab.isPreview)
                        .foregroundStyle(isSelected ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemePalette.secondaryText))
                        .truncationMode(.middle)
                }
                .lineLimit(1)
                .padding(.leading, 8)
                .frame(maxWidth: InterfaceScale.points(180))
                .frame(height: FilesPanelTabStrip.chipHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(ThemePlainButtonStyle(cornerRadius: nil, showsHover: false))
            .simultaneousGesture(TapGesture(count: 2).onEnded(onKeepOpen))
            .accessibilityLabel(Text(verbatim: tab.file.name))
            .accessibilityValue(tab.isPreview ? Text("Preview") : Text(verbatim: ""))
            .accessibilityAddTraits(isSelected ? .isSelected : [])

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(ThemeFont.glyph(.small, weight: .semibold))
                    .foregroundStyle(ThemePalette.secondaryText)
                    .frame(width: InterfaceScale.points(16), height: InterfaceScale.points(16))
                    .contentShape(Rectangle())
            }
            .buttonStyle(ThemePlainButtonStyle(cornerRadius: .small))
            .opacity(isSelected || isHovering ? 1 : 0)
            .help("Close tab")
            .accessibilityLabel("Close \(tab.file.name)")
            .padding(.trailing, 4)
        }
        .background(FilesPanelTabChipBackground(isSelected: isSelected, isHovering: isHovering))
        .onHover { isHovering = $0 }
        .help(Text(verbatim: tab.file.copyablePath))
        .contextMenu { menuItems() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel.fileTab")
    }
}
