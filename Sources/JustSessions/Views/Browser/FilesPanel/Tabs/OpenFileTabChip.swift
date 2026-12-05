import SwiftUI

struct OpenFileTabChip<MenuItems: View>: View {
    let file: ProjectFileReference
    let isPreview: Bool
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
                    Image(systemName: ProjectFileIcon.systemImage(forFileNamed: file.name))
                        .font(ThemeFont.glyph(.control))
                        .foregroundStyle(ThemePalette.secondaryText)
                    Text(verbatim: file.name)
                        .font(ThemeFont.callout.weight(isSelected ? .medium : .regular))
                        .italic(isPreview)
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
            .accessibilityLabel(Text(verbatim: file.name))
            .accessibilityValue(isPreview ? Text("Preview") : Text(verbatim: ""))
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
            .helpTag("Close tab")
            .accessibilityLabel("Close \(file.name)")
            .padding(.trailing, 4)
        }
        .background(FilesPanelTabChipBackground(isSelected: isSelected, isHovering: isHovering))
        .onHover { isHovering = $0 }
        .help(Text(verbatim: file.copyablePath))
        .contextMenu { menuItems() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel.fileTab")
    }
}
