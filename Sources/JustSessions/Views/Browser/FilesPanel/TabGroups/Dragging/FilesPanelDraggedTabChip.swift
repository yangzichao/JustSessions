import SwiftUI

struct FilesPanelDraggedTabChip: View {
    let dragged: FilesPanelTabDrag.Dragged

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: dragged.systemImage)
                .font(ThemeFont.glyph(.control))
                .foregroundStyle(ThemePalette.secondaryText)
            dragged.title
                .font(ThemeFont.callout.weight(.medium))
                .foregroundStyle(ThemePalette.ink)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.horizontal, 8)
        .frame(height: FilesPanelTabStrip.chipHeight)
        .background(ThemePalette.raisedSurface, in: RoundedRectangle(.small))
        .themeShadow(.floating)
        .frame(width: InterfaceScale.points(200))
    }
}
