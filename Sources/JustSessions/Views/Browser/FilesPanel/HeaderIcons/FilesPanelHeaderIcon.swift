import SwiftUI

struct FilesPanelHeaderIcon: View {
    let systemImage: String
    var isOn = false

    var body: some View {
        Image(systemName: systemImage)
            .font(ThemeFont.glyph(.control))
            .foregroundStyle(isOn ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemePalette.secondaryText))
            .frame(width: FilesPanelHeaderIconMetrics.size, height: FilesPanelHeaderIconMetrics.size)
            .contentShape(Rectangle())
    }
}
