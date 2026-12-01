import SwiftUI

struct FilesPanelTabChipBackground: View {
    let isSelected: Bool
    let isHovering: Bool

    var body: some View {
        if isSelected {
            RoundedRectangle(.small)
                .fill(ThemePalette.raisedSurface)
                .themeShadow(.raisedSegment)
        } else if isHovering {
            RoundedRectangle(.small).fill(ThemePalette.hoverFill)
        }
    }
}
